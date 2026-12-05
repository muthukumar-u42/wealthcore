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
}
