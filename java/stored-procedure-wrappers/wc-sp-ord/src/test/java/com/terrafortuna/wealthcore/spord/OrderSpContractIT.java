/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import static org.assertj.core.api.Assertions.assertThat;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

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

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        var ds = new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl"));
        sp = new OrderSpClient(new JdbcTemplate(ds), "wcl_ord");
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
}
