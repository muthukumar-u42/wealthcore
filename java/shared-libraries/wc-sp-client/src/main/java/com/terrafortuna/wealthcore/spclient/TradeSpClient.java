/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;
import java.sql.CallableStatement;
import java.sql.Types;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Client for the TRD COBOL stored procedures (CALL wcl_trd.trdspNNN -> wc-spbridge -> GnuCOBOL TRDSPNNN). They read
 * WCL_TRD, the batch mirror of TRDMAST written by TRDB2900 (JTRDDBMR) after the EOD close. Technical failures (8xxx)
 * are retried with the same request id (JV-SP-02) and then mapped to exceptions, like {@link OrderSpClient}.
 */
public class TradeSpClient {
    private final JdbcTemplate jdbc;
    private final String schema;

    public TradeSpClient(JdbcTemplate jdbc, String schema) {
        this.jdbc = jdbc;
        this.schema = schema;
    }

    /** TRDSP001 trade inquiry. 1001 no trade id, 1404 unknown trade. */
    public TradeInfo trade(String requestId, String tradeId) {
        return OrderSpClient.withRetry(() -> tradeOnce(requestId, tradeId), TradeInfo::result);
    }

    public TradeInfo tradeOnce(String requestId, String tradeId) {
        String sql = "CALL " + schema + ".trdsp001(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, tradeId == null ? "" : tradeId);
            for (int i = 3; i <= 26; i++) {
                int t = i >= 10 && i <= 18 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            return new TradeInfo(tradeId, s(cs, 3), s(cs, 4), s(cs, 5), s(cs, 6), s(cs, 7), s(cs, 8), s(cs, 9),
                    n(cs, 10), n(cs, 11), n(cs, 12), n(cs, 13), n(cs, 14), n(cs, 15), n(cs, 16), n(cs, 17), n(cs, 18),
                    s(cs, 19), s(cs, 20), s(cs, 21), s(cs, 22), s(cs, 23), s(cs, 24),
                    new SpResultCode(s(cs, 25), s(cs, 26)));
        });
    }

    /**
     * TRDSP005 blotter page. {@code scope} A (account) or V (primary advisor); dates yyyyMMdd or null; {@code status}
     * null or one trade status; {@code afterKey} null for the first page; {@code pageSize} 0 = 20, max 20.
     */
    public TradeBlotterPage blotter(String requestId, String scope, String value, String from, String to,
            String status, String afterKey, int pageSize) {
        return OrderSpClient.withRetry(() -> blotterOnce(requestId, scope, value, from, to, status, afterKey,
                pageSize), TradeBlotterPage::result);
    }

    public TradeBlotterPage blotterOnce(String requestId, String scope, String value, String from, String to,
            String status, String afterKey, int pageSize) {
        String sql = "CALL " + schema + ".trdsp005(?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, nz(scope));
            cs.setString(3, nz(value));
            cs.setString(4, nz(from));
            cs.setString(5, nz(to));
            cs.setString(6, nz(status));
            cs.setString(7, nz(afterKey));
            cs.setBigDecimal(8, BigDecimal.valueOf(pageSize));
            for (int i = 9; i <= 14; i++) {
                int t = i == 9 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            BigDecimal c = cs.getBigDecimal(9);
            int count = c == null ? 0 : c.intValue();
            return new TradeBlotterPage(TradeBlotterPage.parse(cs.getString(12), count), "Y".equals(s(cs, 10)),
                    s(cs, 11), new SpResultCode(s(cs, 13), s(cs, 14)));
        });
    }

    /**
     * TRDSP003 maker request (TR06): {@code type} C cancel or R cancel + rebill; the maker must hold TRD-OPS.
     * 1001 bad input, 1403 role, 1404 unknown trade, 1409 cancel record / already cancelled / open request.
     */
    public CancelRequestResult requestCancel(String requestId, String tradeId, String type, String maker,
            String makerRole, String reasonCode, String reasonText) {
        return OrderSpClient.withRetry(() -> requestCancelOnce(requestId, tradeId, type, maker, makerRole,
                reasonCode, reasonText), CancelRequestResult::result);
    }

    public CancelRequestResult requestCancelOnce(String requestId, String tradeId, String type, String maker,
            String makerRole, String reasonCode, String reasonText) {
        String sql = "CALL " + schema + ".trdsp003(?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, nz(tradeId));
            cs.setString(3, nz(type));
            cs.setString(4, nz(maker));
            cs.setString(5, nz(makerRole));
            cs.setString(6, nz(reasonCode));
            cs.setString(7, nz(reasonText));
            for (int i = 8; i <= 11; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new CancelRequestResult(s(cs, 8), nz(tradeId), s(cs, 9), new SpResultCode(s(cs, 10), s(cs, 11)));
        });
    }

    /**
     * TRDSP004 checker decision (TR07): {@code decision} A approve or R reject (text required); checker must hold
     * TRD-SUP and differ from the maker (GS-27). 1403 role / same user, 1404 unknown request, 1409 not pending.
     */
    public CancelRequestResult decideCancel(String requestId, String cancelReqId, String decision, String checker,
            String checkerRole, String text) {
        return OrderSpClient.withRetry(() -> decideCancelOnce(requestId, cancelReqId, decision, checker, checkerRole,
                text), CancelRequestResult::result);
    }

    public CancelRequestResult decideCancelOnce(String requestId, String cancelReqId, String decision,
            String checker, String checkerRole, String text) {
        String sql = "CALL " + schema + ".trdsp004(?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, nz(cancelReqId));
            cs.setString(3, nz(decision));
            cs.setString(4, nz(checker));
            cs.setString(5, nz(checkerRole));
            cs.setString(6, nz(text));
            for (int i = 7; i <= 10; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new CancelRequestResult(nz(cancelReqId), s(cs, 8), s(cs, 7),
                    new SpResultCode(s(cs, 9), s(cs, 10)));
        });
    }

    /** TRDSP006 charges what-if (read-only). 1001 bad input; 1404 account / security / schedule / parameter. */
    public ChargesWhatIf charges(String requestId, ChargesQuery q) {
        return OrderSpClient.withRetry(() -> chargesOnce(requestId, q), ChargesWhatIf::result);
    }

    public ChargesWhatIf chargesOnce(String requestId, ChargesQuery q) {
        String sql = "CALL " + schema + ".trdsp006(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, nz(q.accountNo()));
            cs.setString(3, nz(q.securityId()));
            cs.setString(4, nz(q.side()));
            cs.setBigDecimal(5, zero(q.quantity()));
            cs.setBigDecimal(6, zero(q.price()));
            cs.setBigDecimal(7, zero(q.accruedInterest()));
            cs.setString(8, nz(q.tradeDate()));
            cs.setString(9, nz(q.scheduleId()));
            cs.setString(10, q.eDelivery() ? "Y" : "N");
            cs.setBigDecimal(11, zero(q.householdAum()));
            for (int i = 12; i <= 22; i++) {
                int t = i <= 17 ? Types.NUMERIC : Types.CHAR;
                cs.setNull(i, t);
                cs.registerOutParameter(i, t);
            }
            cs.execute();
            return new ChargesWhatIf(n(cs, 12), n(cs, 13), n(cs, 14), n(cs, 15), n(cs, 16), n(cs, 17), s(cs, 18),
                    s(cs, 19), s(cs, 20), new SpResultCode(s(cs, 21), s(cs, 22)));
        });
    }

    /**
     * TRDSP002 confirm reprint (TR05): {@code delivery} M mail or E e-delivery. 1001 bad input, 1404 unknown trade,
     * 1409 no confirm issued yet (TRD-BR-050) or a reprint already queued.
     */
    public ReprintResult reprint(String requestId, String tradeId, String requestedBy, String delivery) {
        return OrderSpClient.withRetry(() -> reprintOnce(requestId, tradeId, requestedBy, delivery),
                ReprintResult::result);
    }

    public ReprintResult reprintOnce(String requestId, String tradeId, String requestedBy, String delivery) {
        String sql = "CALL " + schema + ".trdsp002(?,?,?,?,?,?,?,?)";
        return jdbc.execute(sql, (CallableStatement cs) -> {
            cs.setString(1, requestId);
            cs.setString(2, nz(tradeId));
            cs.setString(3, nz(requestedBy));
            cs.setString(4, nz(delivery));
            for (int i = 5; i <= 8; i++) {
                cs.setNull(i, Types.CHAR);
                cs.registerOutParameter(i, Types.CHAR);
            }
            cs.execute();
            return new ReprintResult(nz(tradeId), s(cs, 5), s(cs, 6), new SpResultCode(s(cs, 7), s(cs, 8)));
        });
    }

    private static BigDecimal zero(BigDecimal v) {
        return v == null ? BigDecimal.ZERO : v;
    }

    private static String nz(String v) {
        return v == null ? "" : v;
    }

    private static String s(CallableStatement cs, int i) throws java.sql.SQLException {
        String v = cs.getString(i);
        return v == null ? "" : v.strip();
    }

    private static BigDecimal n(CallableStatement cs, int i) throws java.sql.SQLException {
        BigDecimal v = cs.getBigDecimal(i);
        return v == null ? BigDecimal.ZERO : v;
    }
}
