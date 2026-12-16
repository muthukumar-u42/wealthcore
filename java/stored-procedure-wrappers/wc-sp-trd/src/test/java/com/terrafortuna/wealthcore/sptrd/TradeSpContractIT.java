/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.spclient.ChargesQuery;
import com.terrafortuna.wealthcore.spclient.ChargesWhatIf;
import com.terrafortuna.wealthcore.spclient.TradeSpClient;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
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
    static final List<String> REQS = new ArrayList<>();

    static String rid() {
        String r = UUID.randomUUID().toString();
        REQS.add(r);
        return r;
    }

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
            jdbc.update("DELETE FROM wcl_trd.trd_cancel_req WHERE trade_id LIKE 'WCIT2026031%'");
            jdbc.update("DELETE FROM wcl_trd.trd_confirm WHERE payload->>'tradeId' LIKE 'WCIT2026031%'");
            for (String r : REQS) {
                jdbc.update("DELETE FROM wcl_trd.trd_sp_request_log WHERE request_id = ?", r);
            }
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

    @Test
    void cancelMakerCheckerWithSegregationOfDuties() {
        String t = "WCIT20260316TRD0002";
        String mk = rid();
        var made = sp.requestCancelOnce(mk, t, "C", "OPS01", "TRD-OPS", "ERRB", "BOOKED TO WRONG ACCOUNT");
        assertThat(made.result().code()).isEqualTo("0000");
        assertThat(made.cancelReqId()).matches("CX\\d{14}");
        assertThat(made.pending()).isTrue();
        // replay: same request id -> same request, no second row
        var replay = sp.requestCancelOnce(mk, t, "C", "OPS01", "TRD-OPS", "ERRB", "BOOKED TO WRONG ACCOUNT");
        assertThat(replay.cancelReqId()).isEqualTo(made.cancelReqId());
        assertThat(jdbc.queryForObject("SELECT count(*) FROM wcl_trd.trd_cancel_req WHERE trade_id = ?",
                Integer.class, t)).isEqualTo(1);
        // one open request per trade; maker needs TRD-OPS
        assertThat(sp.requestCancelOnce(rid(), t, "R", "OPS02", "TRD-OPS", "ERRP", null).result().code())
                .isEqualTo("1409");
        assertThat(sp.requestCancelOnce(rid(), "WCIT20260316TRD0001", "C", "SUP01", "TRD-SUP", "ERRB", null)
                .result().code()).isEqualTo("1403");
        // cancel records and cancelled trades are final; unknown trade
        assertThat(sp.requestCancelOnce(rid(), "WCIT20260317TRD0003", "C", "OPS01", "TRD-OPS", "ERRB", null)
                .result().code()).isEqualTo("1409");
        assertThat(sp.requestCancelOnce(rid(), "WCIT20260316TRD0001", "C", "OPS01", "TRD-OPS", "ERRB", null)
                .result().code()).isEqualTo("1409");
        assertThat(sp.requestCancelOnce(rid(), "WCIT00000000TRD0000", "C", "OPS01", "TRD-OPS", "ERRB", null)
                .result().code()).isEqualTo("1404");
        // GS-27: maker = checker rejected; wrong role rejected; still pending
        String id = made.cancelReqId();
        var same = sp.decideCancelOnce(rid(), id, "A", "OPS01", "TRD-SUP", null);
        assertThat(same.result().code()).isEqualTo("1403");
        assertThat(same.result().message()).contains("SEGREGATION OF DUTIES");
        assertThat(sp.decideCancelOnce(rid(), id, "A", "OPS02", "TRD-OPS", null).result().code())
                .isEqualTo("1403");
        assertThat(sp.decideCancelOnce(rid(), id, "R", "SUP01", "TRD-SUP", "").result().code()).isEqualTo("1001");
        // different checker -> AP; a second decision is 409; replay of the approval returns AP
        String ck = rid();
        var ok = sp.decideCancelOnce(ck, id, "A", "SUP01", "TRD-SUP", "VERIFIED WITH DESK");
        assertThat(ok.result().code()).isEqualTo("0000");
        assertThat(ok.approved()).isTrue();
        assertThat(ok.tradeId()).isEqualTo(t);
        assertThat(sp.decideCancelOnce(rid(), id, "R", "SUP02", "TRD-SUP", "LATE").result().code())
                .isEqualTo("1409");
        assertThat(sp.decideCancelOnce(ck, id, "A", "SUP01", "TRD-SUP", "VERIFIED WITH DESK").status())
                .isEqualTo("AP");
        assertThat(jdbc.queryForObject("SELECT maker || '/' || checker || '/' || status FROM wcl_trd.trd_cancel_req"
                + " WHERE cancel_req_id = ?", String.class, id)).isEqualTo("OPS01/SUP01/AP");
        assertThat(sp.decideCancelOnce(rid(), "CX00000000000000", "A", "SUP01", "TRD-SUP", null).result().code())
                .isEqualTo("1404");
    }

    static ChargesWhatIf what(String acct, String sec, String side, String qty, String px, String ai, boolean ed,
            String aum) {
        return sp.chargesOnce(UUID.randomUUID().toString(), new ChargesQuery(acct, sec, side, new BigDecimal(qty),
                new BigDecimal(px), new BigDecimal(ai), "20260316", null, ed, new BigDecimal(aum)));
    }

    @Test
    void chargesWhatIfMatchesTheSrsWorkedExamples() {
        // TRD-EX-1 GT-001 buy 1,250 @ 42.1728, household AUM 412,000 (handling waived)
        var ex1 = what("AC00004417", "TFAC", "B", "1250", "42.1728", "0", false, "412000");
        assertThat(ex1.result().code()).isEqualTo("0000");
        assertThat(ex1.principal()).isEqualByComparingTo("52716.00");
        assertThat(ex1.commission()).isEqualByComparingTo("127.72");
        assertThat(ex1.netAmount()).isEqualByComparingTo("52843.72");
        assertThat(ex1.scheduleUsed()).isEqualTo("EQ-STD-0");
        // TRD-EX-4 GT-003 sell 800 @ 118.40: SEC 31 and TAF
        var ex4 = what("AC00003388", "TFAC", "S", "800", "118.40", "0", true, "0");
        assertThat(ex4.commission()).isEqualByComparingTo("169.72");
        assertThat(ex4.secFee()).isEqualByComparingTo("2.64");
        assertThat(ex4.tafFee()).isEqualByComparingTo("0.14");
        assertThat(ex4.netAmount()).isEqualByComparingTo("94547.50");
        // TRD-EX-5 TAF cap: 60,000 shares x 0.000166 = 9.96 -> 8.30; commission capped at 500.00
        var ex5 = what("AC00003388", "TFAC", "S", "60000", "10", "0", true, "0");
        assertThat(ex5.tafFee()).isEqualByComparingTo("8.30");
        assertThat(ex5.commission()).isEqualByComparingTo("500.00");
        // TRD-EX-7 GT-002 bond: $100,000 face @ 101.375 + AI 1,341.67, $2.50 per bond
        var ex7 = what("AC00004417", "NWND31", "B", "100000", "101.375", "1341.67", true, "0");
        assertThat(ex7.principal()).isEqualByComparingTo("101375.00");
        assertThat(ex7.commission()).isEqualByComparingTo("250.00");
        assertThat(ex7.netAmount()).isEqualByComparingTo("102966.67");
        assertThat(ex7.assetClass()).isEqualTo("CB");
        // TRD-BR-032 wrap account; TRD-BR-036 handling (no e-delivery, AUM under 250,000) on a minimum commission
        // the golden seed has no advisory account: add one for this check and remove it afterwards
        jdbc.update("INSERT INTO wcl_cli.cli_account (account_no, client_id, acct_type, status) VALUES"
                + " ('ITTRDADV01', 'CL00003020', 'AD', 'OPEN') ON CONFLICT DO NOTHING");
        ChargesWhatIf wrap;
        try {
            wrap = what("ITTRDADV01", "TFAC", "B", "100", "50", "0", false, "0");
        } finally {
            jdbc.update("DELETE FROM wcl_cli.cli_account WHERE account_no = 'ITTRDADV01'");
        }
        assertThat(wrap.waiverCode()).isEqualTo("WR");
        assertThat(wrap.commission()).isEqualByComparingTo("0");
        var small = what("AC00003388", "TFAC", "B", "100", "50", "0", false, "1000");
        assertThat(small.commission()).isEqualByComparingTo("35.00");
        assertThat(small.handling()).isEqualByComparingTo("5.95");
        assertThat(small.netAmount()).isEqualByComparingTo("5040.95");
        assertThat(what("AC00009999", "TFAC", "B", "100", "50", "0", true, "0").result().code()).isEqualTo("1404");
        assertThat(what("AC00003388", "TFAC", "X", "100", "50", "0", true, "0").result().code()).isEqualTo("1001");
    }

    @Test
    void confirmReprintQueuesOncePerTrade() {
        String t = "WCIT20260316TRD0002";
        String r1 = rid();
        var q = sp.reprintOnce(r1, t, "SVC01", "M");
        assertThat(q.result().code()).isEqualTo("0000");
        assertThat(q.reprintId()).matches("RP\\d{14}");
        assertThat(q.confirmNo()).isEqualTo("C26031600417");
        assertThat(jdbc.queryForObject("SELECT payload->>'status' || '/' || (payload->>'delivery') || '/'"
                + " || (payload->>'confirmKind') FROM wcl_trd.trd_confirm WHERE confirm_id = ?", String.class,
                q.reprintId())).isEqualTo("QUEUED/M/TRADE");
        // replay returns the same reprint; a second request for the trade is refused while one is queued
        assertThat(sp.reprintOnce(r1, t, "SVC01", "M").reprintId()).isEqualTo(q.reprintId());
        assertThat(sp.reprintOnce(rid(), t, "SVC02", "E").result().code()).isEqualTo("1409");
        // TRD-BR-052 the cancel record reprints its cancel confirm
        var cx = sp.reprintOnce(rid(), "WCIT20260317TRD0003", "SVC01", "E");
        assertThat(cx.result().code()).isEqualTo("0000");
        assertThat(jdbc.queryForObject("SELECT payload->>'confirmKind' FROM wcl_trd.trd_confirm WHERE confirm_id = ?",
                String.class, cx.reprintId())).isEqualTo("CANCEL");
        // TRD-BR-050 no confirm issued yet; unknown trade; bad delivery
        jdbc.update("INSERT INTO wcl_trd.trd_trade (trade_id, account_no, trade_date, run_id, status)"
                + " VALUES ('WCIT20260318TRD0004', 'AC0000IT02', DATE '2026-03-18', 'ITTRDSP000000001', 'BK')");
        var nc = sp.reprintOnce(rid(), "WCIT20260318TRD0004", "SVC01", "M");
        assertThat(nc.result().code()).isEqualTo("1409");
        assertThat(nc.result().message()).contains("TRD-BR-050");
        assertThat(sp.reprintOnce(rid(), "WCIT00000000TRD0000", "SVC01", "M").result().code()).isEqualTo("1404");
        assertThat(sp.reprintOnce(rid(), t, "SVC01", "X").result().code()).isEqualTo("1001");
    }
}
