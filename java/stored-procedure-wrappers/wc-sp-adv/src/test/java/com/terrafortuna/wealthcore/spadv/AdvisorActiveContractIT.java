/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorActiveResult;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/** Contract test for ADVSP005. Restores ADV10001 states afterwards. Runs only when WC_PG_URL is set. */
class AdvisorActiveContractIT {
    static AdvisorSpClient sp;
    static JdbcTemplate jdbc;

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        jdbc = new JdbcTemplate(new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl")));
        sp = new AdvisorSpClient(jdbc, "wcl_adv");
    }

    @AfterAll
    static void restore() {
        if (jdbc == null) {
            return;
        }
        jdbc.update("UPDATE wcl_adv.adv_advisor SET status = 'ACTIVE', registrations = 'S7 S66', states = NULL WHERE advisor_id = 'ADV10001'");
    }

    @Test
    void activeForCommissionAndAdvisory() {
        AdvisorActiveResult a = sp.checkActive("ADV10001", "A", "");
        assertThat(a.result().code()).isEqualTo("0000");
        assertThat(a.active()).isEqualTo("Y");
        assertThat(a.status()).isEqualTo("ACTIVE");
        AdvisorActiveResult c = sp.checkActive("ADV10001", "C", "");
        assertThat(c.result().code()).isEqualTo("0000");
    }

    @Test
    void stateLicence() {
        jdbc.update("UPDATE wcl_adv.adv_advisor SET states = 'NY NJ' WHERE advisor_id = 'ADV10001'");
        AdvisorActiveResult ok = sp.checkActive("adv10001", "A", "ny");
        assertThat(ok.result().code()).isEqualTo("0000");
        assertThat(ok.states()).isEqualTo("NY NJ");
        assertThatThrownBy(() -> sp.checkActive("ADV10001", "A", "CA"))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1006");
    }

    @Test
    void rejectsUnknownAndBadId() {
        assertThatThrownBy(() -> sp.checkActive("ADV19999", "", ""))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1404");
        assertThatThrownBy(() -> sp.checkActive("XX10001", "", ""))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1001");
    }
}
