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
