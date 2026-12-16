/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.spclient.BlotterPage;
import com.terrafortuna.wealthcore.spclient.OrderSpClient;
import com.terrafortuna.wealthcore.spclient.SubmitOrderRequest;
import java.math.BigDecimal;
import java.util.UUID;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * Contract test (JV-SP-03) against the real chain: PostgreSQL 16 CALL wcl_ord.ordsp001 -> wc-spbridge ->
 * GnuCOBOL ORDSP001 (GixSQL). Runs only when WC_PG_URL is set (database/postgres/setup.sh done and
 * ORDSP001 compiled with runtime/wcbuild.py), so a plain `mvn verify` stays green on a bare box.
 */
class OrderSpContractIT {
    static OrderSpClient sp;
    static JdbcTemplate acctJdbc;

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        var ds = new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl"));
        acctJdbc = new JdbcTemplate(ds);
        sp = new OrderSpClient(acctJdbc, "wcl_ord");
    }

    @org.junit.jupiter.api.AfterAll
    static void dropEnteredOrders() {
        if (acctJdbc != null) {
            // the golden seed has no orders; orders left here show up as ORDERS blockers in the CLI closure tests
            String mine = "SELECT order_id FROM wcl_ord.ord_order WHERE entered_by = 'ADV10001' AND channel = 'AP'";
            for (String t : new String[] {"ord_override", "ord_check_result"}) {
                acctJdbc.update("DELETE FROM wcl_ord." + t + " WHERE order_id IN (" + mine + ")");
            }
            acctJdbc.update("DELETE FROM wcl_ord.ord_sp_request_log WHERE order_id IN (" + mine + ")");
            acctJdbc.update("DELETE FROM wcl_ord.ord_order WHERE entered_by = 'ADV10001' AND channel = 'AP'");
        }
    }

    static SubmitOrderRequest req(String rid, String acct, String qty) {
        return new SubmitOrderRequest(rid, acct, "B", "TFAC", new BigDecimal(qty), "LM", new BigDecimal("42.25"),
                "DAY", "S", "ADV10001", "AP");
    }

    @Test
    void acceptsAndIsIdempotent() {
        String rid = UUID.randomUUID().toString();
        var first = sp.callOnce(req(rid, "AC00004417", "1250"));
        assertThat(first.result().code()).isEqualTo("0000");
        assertThat(first.orderId()).matches("O\\d{6}\\d{9}");
        var again = sp.callOnce(req(rid, "AC00004417", "1250"));
        assertThat(again.orderId()).isEqualTo(first.orderId());
    }

    @Test
    void rejectsClosingAndClosedAccounts() {
        // CLI-BR-031: only an OPEN account trades; AC00006120 is put through CLOSING / CLOSED and restored
        try {
            for (String st : new String[] {"CLOSING", "CLOSED"}) {
                acctJdbc.update("UPDATE wcl_cli.cli_account SET status = ? WHERE account_no = 'AC00006120'", st);
                var r = sp.callOnce(req(UUID.randomUUID().toString(), "AC00006120", "10")).result();
                assertThat(r.ruleId()).as(st).isEqualTo("ORD-BR-010");
                assertThat(r.message()).as(st).contains("IS NOT OPEN");
            }
        } finally {
            acctJdbc.update("UPDATE wcl_cli.cli_account SET status = 'OPEN' WHERE account_no = 'AC00006120'");
        }
        assertThat(sp.callOnce(req(UUID.randomUUID().toString(), "AC00006120", "10")).result().code())
                .as("accepted again once OPEN").isEqualTo("0000");
    }

    @Test
    void rejectsUnknownAccountAndZeroQty() {
        assertThat(sp.callOnce(req(UUID.randomUUID().toString(), "AC99999999", "10")).result().ruleId())
                .isEqualTo("ORD-BR-010");
        assertThat(sp.callOnce(req(UUID.randomUUID().toString(), "AC00004417", "0")).result().ruleId())
                .isEqualTo("ORD-BR-001");
    }

    @Test
    void statusCheckAndCancelLifecycle() {
        var sub = sp.callOnce(req(UUID.randomUUID().toString(), "AC00004417", "100"));
        assertThat(sub.result().code()).isEqualTo("0000");
        var st = sp.statusOnce(UUID.randomUUID().toString(), sub.orderId());
        assertThat(st.result().code()).isEqualTo("0000");
        assertThat(st.status()).isEqualTo("NW");
        assertThat(st.quantity()).isEqualByComparingTo("100");
        assertThat(sp.checkOnce(req(UUID.randomUUID().toString(), "AC00004417", "0")).ruleId())
                .isEqualTo("ORD-BR-001");
        assertThat(sp.checkOnce(req(UUID.randomUUID().toString(), "AC00004417", "10")).code()).isEqualTo("0000");
        String cxl = UUID.randomUUID().toString();
        var c1 = sp.cancelOnce(cxl, sub.orderId(), "ADV10001", "CLIENT REQUEST");
        assertThat(c1.result().code()).isEqualTo("0000");
        assertThat(c1.status()).isEqualTo("CX");
        var c2 = sp.cancelOnce(cxl, sub.orderId(), "ADV10001", "CLIENT REQUEST");
        assertThat(c2.result().code()).isEqualTo("0000");
        var c3 = sp.cancelOnce(UUID.randomUUID().toString(), sub.orderId(), "ADV10001", "AGAIN");
        assertThat(c3.result().code()).isEqualTo("1409");
        assertThat(sp.statusOnce(UUID.randomUUID().toString(), "O000000000000000").result().code())
                .isEqualTo("1404");
    }

    @Test
    void amendRevalidatesAndIsIdempotent() {
        var sub = sp.callOnce(req(UUID.randomUUID().toString(), "AC00004417", "100"));
        assertThat(sub.result().code()).isEqualTo("0000");
        String id = sub.orderId();
        String rid = UUID.randomUUID().toString();
        var a1 = sp.amendOnce(rid, id, new BigDecimal("150"), new BigDecimal("41.50"), null, "ADV10001", "CLIENT");
        assertThat(a1.result().code()).isEqualTo("0000");
        assertThat(a1.status()).isEqualTo("NW");
        var st = sp.statusOnce(UUID.randomUUID().toString(), id);
        assertThat(st.quantity()).isEqualByComparingTo("150");
        // WC-SP-004: the same request id returns the first result, no second change
        var a2 = sp.amendOnce(rid, id, new BigDecimal("150"), new BigDecimal("41.50"), null, "ADV10001", "CLIENT");
        assertThat(a2.result().code()).isEqualTo("0000");
        assertThat(sp.amendOnce(UUID.randomUUID().toString(), id, new BigDecimal("150"), null, "", "ADV10001", "")
                .result().code()).isEqualTo("1001");
        // the amended order must pass the submit rules: market-only TIF rule does not apply, quantity 0 keeps 150,
        // a limit order keeps a limit price; GTC is allowed for LM
        assertThat(sp.amendOnce(UUID.randomUUID().toString(), id, null, null, "GTC", "ADV10001", "")
                .result().code()).isEqualTo("0000");
        assertThat(sp.amendOnce(UUID.randomUUID().toString(), id, new BigDecimal("-5"), null, null, "ADV10001", "")
                .result().ruleId()).isEqualTo("ORD-BR-001");
        sp.cancelOnce(UUID.randomUUID().toString(), id, "ADV10001", "DONE");
        var late = sp.amendOnce(UUID.randomUUID().toString(), id, new BigDecimal("200"), null, null, "ADV10001", "");
        assertThat(late.result().code()).isEqualTo("1409");
        assertThat(late.status()).isEqualTo("CX");
        assertThat(sp.amendOnce(UUID.randomUUID().toString(), "O000000000000000", new BigDecimal("1"), null, null,
                "ADV10001", "").result().code()).isEqualTo("1404");
    }

    @Test
    void blotterPagesNewestFirstWithKeyset() {
        String[] ids = new String[3];
        for (int i = 0; i < 3; i++) {
            ids[i] = sp.callOnce(req(UUID.randomUUID().toString(), "AC00004417", String.valueOf(10 + i))).orderId();
        }
        var p1 = sp.blotterOnce(UUID.randomUUID().toString(), "A", "AC00004417", "OP", null, 2);
        assertThat(p1.result().code()).isEqualTo("0000");
        assertThat(p1.rows()).extracting(BlotterPage.Row::orderId).containsExactly(ids[2], ids[1]);
        assertThat(p1.rows().get(0).quantity()).isEqualByComparingTo("12");
        assertThat(p1.rows().get(0).limitPrice()).isEqualByComparingTo("42.25");
        assertThat(p1.rows().get(0).status()).isEqualTo("NW");
        assertThat(p1.rows().get(0).created()).matches("\\d{12}");
        assertThat(p1.more()).isTrue();
        assertThat(p1.nextKey()).isEqualTo(ids[1]);
        var p2 = sp.blotterOnce(UUID.randomUUID().toString(), "A", "AC00004417", "OP", p1.nextKey(), 2);
        assertThat(p2.rows().get(0).orderId()).isEqualTo(ids[0]);
        // the user scope sees the same newest order; a cancelled order leaves the open filter
        sp.cancelOnce(UUID.randomUUID().toString(), ids[2], "ADV10001", "TEST");
        var open = sp.blotterOnce(UUID.randomUUID().toString(), "U", "ADV10001", "OP", null, 1);
        assertThat(open.rows().get(0).orderId()).isEqualTo(ids[1]);
        var cx = sp.blotterOnce(UUID.randomUUID().toString(), "U", "ADV10001", "CX", null, 1);
        assertThat(cx.rows().get(0).orderId()).isEqualTo(ids[2]);
        assertThat(sp.blotterOnce(UUID.randomUUID().toString(), "X", "ADV10001", "", null, 1).result().code())
                .isEqualTo("1001");
        assertThat(sp.blotterOnce(UUID.randomUUID().toString(), "A", "AC00004417", "ZZ", null, 1).result().code())
                .isEqualTo("1001");
        assertThat(sp.blotterOnce(UUID.randomUUID().toString(), "A", "AC00004417", "", null, 21).result().code())
                .isEqualTo("1001");
    }

    static SubmitOrderRequest leveraged(String rid, String solicited) {
        // AC00009002: risk tolerance 2, objective INCOME; ZLVG3X is a class-5 LEVERAGED-ET
        return new SubmitOrderRequest(rid, "AC00009002", "B", "ZLVG3X", new BigDecimal("100"), "MK", null,
                "DAY", solicited, "ADV10001", "AP");
    }

    @Test
    void suitabilityWarnsUnsolicitedAndRejectsSolicited() {
        // ORD-BR-030 (class 5 vs tolerance 2) and ORD-BR-032 (leveraged for INCOME): WA unsolicited -> held
        var held = sp.callOnce(leveraged(UUID.randomUUID().toString(), "U"));
        assertThat(held.result().code()).isEqualTo("0000");
        assertThat(held.heldForAcknowledgement()).isTrue();
        assertThat(held.suitabilityHits()).containsExactly("ORD-BR-030", "ORD-BR-032");
        var jdbc = new JdbcTemplate(new DriverManagerDataSource(System.getenv("WC_PG_URL"),
                System.getenv().getOrDefault("WC_PG_USER", "wcl"), System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl")));
        assertThat(jdbc.queryForObject("SELECT suit_result FROM wcl_ord.ord_order WHERE order_id = ?", String.class,
                held.orderId())).isEqualTo("WH");
        assertThat(jdbc.queryForList("SELECT rule_id || ':' || result FROM wcl_ord.ord_check_result"
                + " WHERE order_id = ? ORDER BY rule_id", String.class, held.orderId()))
                .containsExactly("ORD-BR-030:WA", "ORD-BR-032:WA");
        // the same trade solicited fails: rejected 1030 and nothing is stored
        var fail = sp.callOnce(leveraged(UUID.randomUUID().toString(), "S"));
        assertThat(fail.result().code()).isEqualTo("1030");
        assertThat(fail.orderId()).isBlank();
        assertThat(fail.suitabilityHits()).containsExactly("ORD-BR-030", "ORD-BR-032");
        // ORDSP004 what-if reports the same outcomes without writing
        assertThat(sp.checkOnce(leveraged(UUID.randomUUID().toString(), "S")).code()).isEqualTo("1030");
        var wi = sp.checkOnce(leveraged(UUID.randomUUID().toString(), "U"));
        assertThat(wi.code()).isEqualTo("0000");
        assertThat(wi.message()).contains("WARNINGS NEED ACKNOWLEDGEMENT: ORD-BR-030 ORD-BR-032");
        // a suitable trade stores PA
        var ok = sp.callOnce(req(UUID.randomUUID().toString(), "AC00004417", "10"));
        assertThat(jdbc.queryForObject("SELECT suit_result FROM wcl_ord.ord_order WHERE order_id = ?", String.class,
                ok.orderId())).isEqualTo("PA");
    }

    @Test
    void acknowledgementReleasesHeldOrder() {
        // unsolicited leveraged buy is held with ORD-BR-030 and ORD-BR-032 warnings
        var held = sp.callOnce(leveraged(UUID.randomUUID().toString(), "U"));
        assertThat(held.heldForAcknowledgement()).isTrue();
        String id = held.orderId();
        // unsolicited needs the client acknowledgement, not an advisor rationale
        assertThat(sp.ackOnce(UUID.randomUUID().toString(), id, "ORD-BR-030", "R", "ADV10001", "WHY").result()
                .code()).isEqualTo("1001");
        assertThat(sp.ackOnce(UUID.randomUUID().toString(), id, "ORD-BR-031", "C", "ADV10001", "").result().code())
                .isEqualTo("1404");
        String rid = UUID.randomUUID().toString();
        var first = sp.ackOnce(rid, id, "ORD-BR-030", "C", "ADV10001", "CLIENT SIGNED RISK DISCLOSURE");
        assertThat(first.result().code()).isEqualTo("0000");
        assertThat(first.remaining()).isEqualTo(1);
        assertThat(first.suitResult()).isEqualTo("WH");
        // same request id replays the first result (WC-SP-004)
        var replay = sp.ackOnce(rid, id, "ORD-BR-030", "C", "ADV10001", "CLIENT SIGNED RISK DISCLOSURE");
        assertThat(replay.result()).isEqualTo(first.result());
        assertThat(replay.remaining()).isEqualTo(1);
        assertThat(sp.ackOnce(UUID.randomUUID().toString(), id, "ORD-BR-030", "C", "ADV10001", "").result().code())
                .isEqualTo("1409");
        var last = sp.ackOnce(UUID.randomUUID().toString(), id, "ALL", "C", "ADV10001", "");
        assertThat(last.result().code()).isEqualTo("0000");
        assertThat(last.released()).isTrue();
        assertThat(sp.ackOnce(UUID.randomUUID().toString(), id, "ALL", "C", "ADV10001", "").result().code())
                .isEqualTo("1409");
        var jdbc = new JdbcTemplate(new DriverManagerDataSource(System.getenv("WC_PG_URL"),
                System.getenv().getOrDefault("WC_PG_USER", "wcl"), System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl")));
        assertThat(jdbc.queryForList("SELECT rule_id || ':' || ack_type || ':' || ack_by FROM wcl_ord.ord_check_result"
                + " WHERE order_id = ? ORDER BY rule_id", String.class, id))
                .containsExactly("ORD-BR-030:C:ADV10001", "ORD-BR-032:C:ADV10001");
        // a PA order has nothing to acknowledge
        var pa = sp.callOnce(req(UUID.randomUUID().toString(), "AC00004417", "5"));
        assertThat(sp.ackOnce(UUID.randomUUID().toString(), pa.orderId(), "ALL", "R", "ADV10001", "N/A").result()
                .code()).isEqualTo("1404");
    }
}
