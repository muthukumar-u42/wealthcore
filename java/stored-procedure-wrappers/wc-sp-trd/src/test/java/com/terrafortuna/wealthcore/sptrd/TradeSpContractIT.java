/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.spclient.TradeSpClient;
import java.util.UUID;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * Contract test against the real chain: PostgreSQL 16 CALL wcl_trd.trdsp00n -> wc-spbridge -> GnuCOBOL TRDSP00n.
 * Fixture trades (account AC0000IT01, run id ITTRDSP...) are inserted the way TRDB2900 mirrors them and removed at
 * the end. Runs only when WC_PG_URL is set.
 */
class TradeSpContractIT {
    static final String ACCT = "AC0000IT01";
    static TradeSpClient sp;
    static JdbcTemplate jdbc;

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        jdbc = new JdbcTemplate(new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl")));
        sp = new TradeSpClient(jdbc, "wcl_trd");
        cleanup();
        // three trades on two dates; the cancel record mirrors IT0001 (GT-001 amounts, TRD-EX-1)
        String ins = "INSERT INTO wcl_trd.trd_trade (trade_id, order_id, trade_date, avg_price, principal, accrued_int,"
                + " commission, sec_fee, taf_fee, net_amount, status, run_id, stage, account_no, side, security_id,"
                + " symbol, filled_qty, other_fee, settle_date, confirm_no, reversal_ind, orig_trade_id, advisor_id)"
                + " VALUES (?, 'O260316000000417', DATE '2026-03-16', 42.172800, ?, 0, 127.72, 0, 0, ?, ?,"
                + " 'ITTRDSP000000001', 'GLX', ?, 'B', 'TFAC', 'TFAC', 1250, 0, DATE '2026-03-17', 'C26031600417', ?,"
                + " ?, 'ADVIT001')";
        jdbc.update(ins, "WCIT20260316TRD0001", 52716.00, 52843.72, "CX", ACCT, null, null);
        jdbc.update(ins, "WCIT20260316TRD0002", 52716.00, 52843.72, "JP", ACCT, null, null);
        jdbc.update(ins.replace("DATE '2026-03-16'", "DATE '2026-03-17'"), "WCIT20260317TRD0003", -52716.00,
                -52843.72, "BK", ACCT, "C", "WCIT20260316TRD0001");
    }

    @AfterAll
    static void cleanup() {
        if (jdbc != null) {
            jdbc.update("DELETE FROM wcl_trd.trd_trade WHERE run_id = 'ITTRDSP000000001'");
        }
    }

    @Test
    void inquiryReturnsTheMirroredTrade() {
        var t = sp.tradeOnce(UUID.randomUUID().toString(), "WCIT20260316TRD0002");
        assertThat(t.result().code()).isEqualTo("0000");
        assertThat(t.accountNo()).isEqualTo(ACCT);
        assertThat(t.avgPrice()).isEqualByComparingTo("42.1728");
        assertThat(t.principal()).isEqualByComparingTo("52716.00");
        assertThat(t.netAmount()).isEqualByComparingTo("52843.72");
        assertThat(t.totalCharges()).isEqualByComparingTo("127.72");
        assertThat(t.tradeDate()).isEqualTo("20260316");
        assertThat(t.settleDate()).isEqualTo("20260317");
        assertThat(t.confirmNo()).isEqualTo("C26031600417");
        var cx = sp.tradeOnce(UUID.randomUUID().toString(), "WCIT20260317TRD0003");
        assertThat(cx.cancelRecord()).isTrue();
        assertThat(cx.origTradeId()).isEqualTo("WCIT20260316TRD0001");
        assertThat(cx.netAmount()).isEqualByComparingTo("-52843.72");
        assertThat(sp.tradeOnce(UUID.randomUUID().toString(), "WCIT00000000TRD0000").result().code())
                .isEqualTo("1404");
        assertThat(sp.tradeOnce(UUID.randomUUID().toString(), "").result().code()).isEqualTo("1001");
    }

    @Test
    void blotterPagesNewestFirstAndFilters() {
        var p1 = sp.blotterOnce(UUID.randomUUID().toString(), "A", ACCT, null, null, null, null, 2);
        assertThat(p1.result().code()).isEqualTo("0000");
        assertThat(p1.rows()).extracting(r -> r.tradeId())
                .containsExactly("WCIT20260317TRD0003", "WCIT20260316TRD0002");
        assertThat(p1.more()).isTrue();
        assertThat(p1.rows().get(0).reversalInd()).isEqualTo("C");
        assertThat(p1.rows().get(0).netAmount()).isEqualByComparingTo("-52843.72");
        var p2 = sp.blotterOnce(UUID.randomUUID().toString(), "A", ACCT, null, null, null, p1.nextKey(), 2);
        assertThat(p2.rows()).extracting(r -> r.tradeId()).containsExactly("WCIT20260316TRD0001");
        assertThat(p2.more()).isFalse();
        var byAdv = sp.blotterOnce(UUID.randomUUID().toString(), "V", "ADVIT001", "20260316", "20260316", "JP", null, 0);
        assertThat(byAdv.rows()).extracting(r -> r.tradeId()).containsExactly("WCIT20260316TRD0002");
        assertThat(sp.blotterOnce(UUID.randomUUID().toString(), "X", ACCT, null, null, null, null, 0).result().code())
                .isEqualTo("1001");
        assertThat(sp.blotterOnce(UUID.randomUUID().toString(), "A", ACCT, "20260320", "20260316", null, null, 0)
                .result().code()).isEqualTo("1001");
    }
}
