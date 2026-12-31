/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.PayoutStatementResult;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/** Contract test for ADVSP006. Removes the payout row it inserts. Runs only when WC_PG_URL is set. */
class AdvisorPayoutContractIT {
    static AdvisorSpClient sp;
    static JdbcTemplate jdbc;

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        jdbc = new JdbcTemplate(new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl")));
        sp = new AdvisorSpClient(jdbc, "wcl_adv");
        cleanup();
        jdbc.update("INSERT INTO wcl_adv.adv_payout (advisor_id, period, gross_prod, adjusted_prod, payout, deferred, clawbacks, net, run_id) "
                + "VALUES ('ADV10001', 202603, 127.72, 127.72, '30.65', '0.00', '0.00', 30.65, 'ADVSP006')");
    }

    @AfterAll
    static void restore() {
        if (jdbc != null) {
            cleanup();
        }
    }

    static void cleanup() {
        jdbc.update("DELETE FROM wcl_adv.adv_payout WHERE advisor_id = 'ADV10001' AND period = 202603 AND run_id = 'ADVSP006'");
    }

    @Test
    void findsStatement() {
        PayoutStatementResult r = sp.payoutStatement("ADV10001", "202603");
        assertThat(r.result().code()).isEqualTo("0000");
        assertThat(r.grossProd()).isEqualTo("127.72");
        assertThat(r.payout()).isEqualTo("30.65");
        assertThat(r.net()).isEqualTo("30.65");
    }

    @Test
    void rejectsMissingAndBadPeriod() {
        assertThatThrownBy(() -> sp.payoutStatement("ADV10002", "202603"))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1404");
        assertThatThrownBy(() -> sp.payoutStatement("ADV10001", "202613"))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1001");
    }
}
