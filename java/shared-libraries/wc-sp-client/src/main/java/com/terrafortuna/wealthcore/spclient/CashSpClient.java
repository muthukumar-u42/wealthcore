/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Types;
import java.util.Set;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Wrapper for the CSH stored procedures: CSHSP001 balance inquiry, CSHSP002 available to withdraw.
 * Same retry contract as {@link OrderSpClient} (JV-SP-02: 8xxx retried with the same request id, at most 3 times).
 */
public class CashSpClient {
    /** CSHSP002 codes that are a withdrawal decision rather than a failure. */
    static final Set<String> DECISIONS = Set.of("0000", "1422", "1423");
    private final JdbcTemplate jdbc;
    private final String schema;

    public CashSpClient(JdbcTemplate jdbc, String schema) {
        this.jdbc = jdbc;
        this.schema = schema;
    }

    /** CSHSP001. asOf YYYYMMDD or null for the latest balance. 1404 when the account does not exist. */
    public CashBalance balances(String requestId, String accountNo, String asOf) {
        return OrderSpClient.withRetry(() -> balancesOnce(requestId, accountNo, asOf), CashBalance::result);
    }

    /** CSHSP002. Returns the decision for 0000/1422/1423; throws on 1404, 1400 and technical failures. */
    public WithdrawalCheck availableToWithdraw(String requestId, String accountNo, BigDecimal amount) {
        WithdrawalCheck last = null;
        for (int attempt = 1; attempt <= OrderSpClient.MAX_ATTEMPTS; attempt++) {
            last = withdrawOnce(requestId, accountNo, amount);
            if (!last.result().technical()) {
                break;
            }
        }
        if (!DECISIONS.contains(last.result().code())) {
            WcException.raiseIfFailed(last.result());
        }
        return last;
    }

    public CashBalance balancesOnce(String requestId, String accountNo, String asOf) {
        String sql = "CALL " + schema + ".cshsp001(?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, accountNo);
            cs.setString(3, asOf == null ? "" : asOf);
            for (int i = 4; i <= 13; i++) {
                int t = (i >= 5 && i <= 11) ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            return new CashBalance(accountNo, trim(cs.getString(4)), cs.getBigDecimal(5), cs.getBigDecimal(6),
                    cs.getBigDecimal(7), cs.getBigDecimal(8), cs.getBigDecimal(9), cs.getBigDecimal(10),
                    cs.getBigDecimal(11), new SpResultCode(trim(cs.getString(12)), trim(cs.getString(13))));
        });
    }

    public WithdrawalCheck withdrawOnce(String requestId, String accountNo, BigDecimal amount) {
        String sql = "CALL " + schema + ".cshsp002(?,?,?,?,?,?,?,?)";
        BigDecimal req = amount == null ? BigDecimal.ZERO : amount;
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, accountNo);
            cs.setBigDecimal(3, req);
            cs.setNull(4, Types.NUMERIC);
            cs.registerOutParameter(4, Types.NUMERIC);
            for (int i = 5; i <= 8; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new WithdrawalCheck(accountNo, req, cs.getBigDecimal(4), "Y".equals(trim(cs.getString(5))),
                    trim(cs.getString(6)), new SpResultCode(trim(cs.getString(7)), trim(cs.getString(8))));
        });
    }

    private static String trim(String s) {
        return s == null ? "" : s.strip();
    }
}
