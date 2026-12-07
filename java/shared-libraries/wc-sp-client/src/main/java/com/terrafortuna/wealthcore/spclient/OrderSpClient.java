/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Types;
import java.util.function.Function;
import java.util.function.Supplier;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Wrapper for the ORD stored procedures (ORDSP001 submit, ORDSP002 amend, ORDSP003 cancel, ORDSP004 what-if,
 * ORDSP005 status, ORDSP006 blotter page). Same code on DB2 and on the local PostgreSQL 16 substitute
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
        return withRetry(() -> callOnce(r), SubmitOrderResult::result);
    }

    /**
     * ORDSP002 amend quantity / limit / TIF of an unexecuted order (NW/SA/RT); null or zero keeps the current value.
     * The amended order is re-validated with the submit rules and goes back to NW. 1001 nothing to amend, 1xxx rule
     * reject, 1404 not found, 1409 not amendable or changed meanwhile.
     */
    public AmendOrderResult amendOrder(String requestId, String orderId, BigDecimal qty, BigDecimal limitPx, String tif,
            String enteredBy, String reason) {
        return withRetry(() -> amendOnce(requestId, orderId, qty, limitPx, tif, enteredBy, reason),
                AmendOrderResult::result);
    }

    public AmendOrderResult amendOnce(String requestId, String orderId, BigDecimal qty, BigDecimal limitPx,
            String tif, String enteredBy, String reason) {
        String sql = "CALL " + schema + ".ordsp002(?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, orderId);
            cs.setBigDecimal(3, qty == null ? BigDecimal.ZERO : qty);
            cs.setBigDecimal(4, limitPx == null ? BigDecimal.ZERO : limitPx);
            cs.setString(5, tif == null ? "" : tif);
            cs.setString(6, enteredBy);
            cs.setString(7, reason == null ? "" : reason);
            for (int i = 8; i <= 10; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new AmendOrderResult(orderId, trim(cs.getString(8)),
                    new SpResultCode(trim(cs.getString(9)), trim(cs.getString(10))));
        });
    }

    /** ORDSP003 cancel an unexecuted order (NW/SA/RT). 1404 not found, 1409 not cancellable. */
    public CancelOrderResult cancelOrder(String requestId, String orderId, String enteredBy, String reason) {
        return withRetry(() -> cancelOnce(requestId, orderId, enteredBy, reason), CancelOrderResult::result);
    }

    /**
     * ORDSP007 acknowledge a suitability warning on a held order. {@code ruleId} one ORD-BR-03x rule or ALL;
     * {@code ackType} C = client acknowledgement (unsolicited), R = advisor rationale (solicited, text
     * required). 1001 bad input or wrong type, 1404 order/warning not found, 1409 not open or already done.
     */
    public AckWarningResult acknowledgeWarning(String requestId, String orderId, String ruleId, String ackType,
            String ackBy, String text) {
        return withRetry(() -> ackOnce(requestId, orderId, ruleId, ackType, ackBy, text), AckWarningResult::result);
    }

    public AckWarningResult ackOnce(String requestId, String orderId, String ruleId, String ackType, String ackBy,
            String text) {
        String sql = "CALL " + schema + ".ordsp007(?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, orderId);
            cs.setString(3, ruleId == null || ruleId.isBlank() ? "ALL" : ruleId);
            cs.setString(4, ackType == null ? "" : ackType);
            cs.setString(5, ackBy == null ? "" : ackBy);
            cs.setString(6, text == null ? "" : text);
            for (int i = 7; i <= 10; i++) {
                int t = i == 7 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            BigDecimal n = cs.getBigDecimal(7);
            return new AckWarningResult(orderId, n == null ? 0 : n.intValue(), trim(cs.getString(8)),
                    new SpResultCode(trim(cs.getString(9)), trim(cs.getString(10))));
        });
    }

    /** ORDSP004 pre-trade checks only; nothing is written. Returns the 0000 result or throws on a reject. */
    public SpResultCode checkOrder(SubmitOrderRequest r) {
        return withRetry(() -> checkOnce(r), Function.identity());
    }

    /** ORDSP005 order status. 1404 when the order does not exist. */
    public OrderStatus orderStatus(String requestId, String orderId) {
        return withRetry(() -> statusOnce(requestId, orderId), OrderStatus::result);
    }

    /**
     * ORDSP006 blotter page. {@code scope} A (account) or U (entered by); {@code status} blank, OP (open) or one
     * status; {@code afterKey} null for the first page; {@code pageSize} 0 = 20, max 20. 1001 on a bad filter.
     */
    public BlotterPage blotter(String requestId, String scope, String value, String status, String afterKey,
            int pageSize) {
        return withRetry(() -> blotterOnce(requestId, scope, value, status, afterKey, pageSize), BlotterPage::result);
    }

    public BlotterPage blotterOnce(String requestId, String scope, String value, String status, String afterKey,
            int pageSize) {
        String sql = "CALL " + schema + ".ordsp006(?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, scope == null ? "" : scope);
            cs.setString(3, value == null ? "" : value);
            cs.setString(4, status == null ? "" : status);
            cs.setString(5, afterKey == null ? "" : afterKey);
            cs.setBigDecimal(6, BigDecimal.valueOf(pageSize));
            for (int i = 7; i <= 12; i++) {
                int t = i == 7 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            BigDecimal n = cs.getBigDecimal(7);
            int count = n == null ? 0 : n.intValue();
            return new BlotterPage(BlotterPage.parse(cs.getString(10), count), "Y".equals(trim(cs.getString(8))),
                    trim(cs.getString(9)), new SpResultCode(trim(cs.getString(11)), trim(cs.getString(12))));
        });
    }

    /** JV-SP-02: retry 8xxx up to MAX_ATTEMPTS with the same request id, then map to exceptions. */
    static <T> T withRetry(Supplier<T> call, Function<T, SpResultCode> code) {
        T last = null;
        for (int attempt = 1; attempt <= MAX_ATTEMPTS; attempt++) {
            last = call.get();
            if (!code.apply(last).technical()) {
                break;
            }
        }
        WcException.raiseIfFailed(code.apply(last));
        return last;
    }

    public CancelOrderResult cancelOnce(String requestId, String orderId, String enteredBy, String reason) {
        String sql = "CALL " + schema + ".ordsp003(?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, orderId);
            cs.setString(3, enteredBy);
            cs.setString(4, reason == null ? "" : reason);
            for (int i = 5; i <= 7; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new CancelOrderResult(orderId, trim(cs.getString(5)),
                    new SpResultCode(trim(cs.getString(6)), trim(cs.getString(7))));
        });
    }

    public SpResultCode checkOnce(SubmitOrderRequest r) {
        String sql = "CALL " + schema + ".ordsp004(?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            bindTicket(cs, r);
            for (int i = 12; i <= 13; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new SpResultCode(trim(cs.getString(12)), trim(cs.getString(13)));
        });
    }

    public OrderStatus statusOnce(String requestId, String orderId) {
        String sql = "CALL " + schema + ".ordsp005(?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, orderId);
            for (int i = 3; i <= 13; i++) {
                int t = (i == 7 || i == 9) ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            return new OrderStatus(orderId, trim(cs.getString(3)), trim(cs.getString(4)), trim(cs.getString(5)),
                    trim(cs.getString(6)), cs.getBigDecimal(7), trim(cs.getString(8)), cs.getBigDecimal(9),
                    trim(cs.getString(10)), trim(cs.getString(11)),
                    new SpResultCode(trim(cs.getString(12)), trim(cs.getString(13))));
        });
    }

    private static void bindTicket(CallableStatement cs, SubmitOrderRequest r) throws java.sql.SQLException {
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
    }

    /** One invocation, no mapping to exceptions (contract tests use this to see raw codes). */
    public SubmitOrderResult callOnce(SubmitOrderRequest r) {
        String sql = "CALL " + schema + ".ordsp001(?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            bindTicket(cs, r);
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
