/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import java.sql.CallableStatement;
import java.sql.Types;
import java.util.Set;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Wrapper for the REF stored procedures: REFSP011 security lookup, REFSP015 CUSIP validate.
 * Same retry contract as {@link OrderSpClient} (JV-SP-02: 8xxx retried with the same request id, at most 3 times).
 */
public class RefSpClient {
    /** Lookup key types accepted by REFSP011. */
    public enum KeyType {
        SECURITY_ID("S"), CUSIP("C"), SYMBOL("Y");

        final String code;

        KeyType(String code) {
            this.code = code;
        }
    }

    /** REFSP015 codes that are a validation answer rather than a failure. */
    static final Set<String> CUSIP_ANSWERS = Set.of("0000", "1001", "1002");
    private final JdbcTemplate jdbc;
    private final String schema;

    public RefSpClient(JdbcTemplate jdbc, String schema) {
        this.jdbc = jdbc;
        this.schema = schema;
    }

    /** REFSP011. Throws BusinessRule on 1404 (not found) / 1001 (bad key type), Technical after retries. */
    public SecurityInfo lookup(String requestId, KeyType type, String value) {
        SecurityInfo s = OrderSpClient.withRetry(() -> lookupOnce(requestId, type, value), SecurityInfo::result);
        return s;
    }

    /** REFSP015. Returns the answer for 0000/1001/1002; throws on 1012 (bad character) and technical failures. */
    public CusipCheck validateCusip(String requestId, String cusip) {
        CusipCheck last = null;
        for (int attempt = 1; attempt <= OrderSpClient.MAX_ATTEMPTS; attempt++) {
            last = cusipOnce(requestId, cusip);
            if (!last.result().technical()) {
                break;
            }
        }
        if (!CUSIP_ANSWERS.contains(last.result().code())) {
            WcException.raiseIfFailed(last.result());
        }
        return last;
    }

    public SecurityInfo lookupOnce(String requestId, KeyType type, String value) {
        String sql = "CALL " + schema + ".refsp011(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, type.code);
            cs.setString(3, value == null ? "" : value);
            for (int i = 4; i <= 15; i++) {
                int t = i == 11 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            return new SecurityInfo(trim(cs.getString(4)), trim(cs.getString(5)), trim(cs.getString(6)),
                    trim(cs.getString(7)), trim(cs.getString(8)), trim(cs.getString(9)), trim(cs.getString(10)),
                    cs.getBigDecimal(11) == null ? 0 : cs.getBigDecimal(11).intValue(),
                    "Y".equals(trim(cs.getString(12))), "Y".equals(trim(cs.getString(13))),
                    new SpResultCode(trim(cs.getString(14)), trim(cs.getString(15))));
        });
    }

    public CusipCheck cusipOnce(String requestId, String cusip) {
        String sql = "CALL " + schema + ".refsp015(?,?,?,?,?,?,?,?)";
        String in = cusip == null ? "" : cusip.strip();
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, in);
            for (int i = 3; i <= 8; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new CusipCheck(in, trim(cs.getString(3)), "Y".equals(trim(cs.getString(4))),
                    trim(cs.getString(5)), trim(cs.getString(6)),
                    new SpResultCode(trim(cs.getString(7)), trim(cs.getString(8))));
        });
    }

    private static String trim(String s) {
        return s == null ? "" : s.strip();
    }
}
