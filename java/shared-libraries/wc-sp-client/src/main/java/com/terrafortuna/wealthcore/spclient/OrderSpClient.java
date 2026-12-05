/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Types;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Wrapper for the ORD stored procedures. Same code on DB2 and on the local PostgreSQL 16 substitute
 * (CALL wcl_ord.ordsp001 -> wc-spbridge -> GnuCOBOL ORDSP001); only the JDBC URL/schema differ.
 *
 * <ul>
 *   <li>JV-SP-01: the caller's transaction owns the commit.</li>
 *   <li>JV-SP-02: technical failures (8xxx) are retried at most 3 times with the SAME request id;
 *       business rejects (1xxx) are never retried.</li>
 * </ul>
 */
public class OrderSpClient {
    static final int MAX_ATTEMPTS = 3;
    private final JdbcTemplate jdbc;
    private final String schema;

    public OrderSpClient(JdbcTemplate jdbc, String schema) {
        this.jdbc = jdbc;
        this.schema = schema;
    }

    /** ORDSP001 submit order. Throws {@link WcException.BusinessRule} on 1xxx after the call. */
    public SubmitOrderResult submitOrder(SubmitOrderRequest r) {
        SubmitOrderResult last = null;
        for (int attempt = 1; attempt <= MAX_ATTEMPTS; attempt++) {
            last = callOnce(r);
            if (!last.result().technical()) {
                break;
            }
        }
        WcException.raiseIfFailed(last.result());
        return last;
    }

    /** One invocation, no mapping to exceptions (contract tests use this to see raw codes). */
    public SubmitOrderResult callOnce(SubmitOrderRequest r) {
        String sql = "CALL " + schema + ".ordsp001(?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, r.requestId());
            cs.setString(2, r.accountNo());
            cs.setString(3, pad(r.side(), 2));
            cs.setString(4, r.securityId());
            cs.setBigDecimal(5, r.qty());
            cs.setString(6, r.orderType());
            cs.setBigDecimal(7, r.limitPrice() == null ? BigDecimal.ZERO : r.limitPrice());
            cs.setString(8, r.tif());
            cs.setString(9, r.solicited());
            cs.setString(10, r.enteredBy());
            cs.setString(11, r.channel());
            cs.setNull(12, Types.CHAR);
            cs.setNull(13, Types.CHAR);
            cs.setNull(14, Types.CHAR);
            cs.registerOutParameter(12, Types.CHAR);
            cs.registerOutParameter(13, Types.CHAR);
            cs.registerOutParameter(14, Types.CHAR);
            cs.execute();
            String orderId = trim(cs.getString(12));
            return new SubmitOrderResult(orderId, new SpResultCode(trim(cs.getString(13)), trim(cs.getString(14))));
        });
    }

    private static String pad(String s, int n) {
        String v = s == null ? "" : s;
        return v.length() >= n ? v : v + " ".repeat(n - v.length());
    }

    private static String trim(String s) {
        return s == null ? "" : s.strip();
    }
}
