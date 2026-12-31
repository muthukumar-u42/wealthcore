/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.UpdateRegistrationsRequest;
import com.terrafortuna.wealthcore.spclient.UpdateRegistrationsResult;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/** Contract test for ADVSP002. Restores ADV10001 afterwards. Runs only when WC_PG_URL is set. */
class AdvisorRegistrationsContractIT {
    static AdvisorSpClient sp;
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
        sp = new AdvisorSpClient(jdbc, "wcl_adv");
    }

    @AfterAll
    static void restore() {
        if (jdbc == null) {
            return;
        }
        jdbc.update("UPDATE wcl_adv.adv_advisor SET status = 'ACTIVE', registrations = 'S7 S66', states = NULL WHERE advisor_id = 'ADV10001'");
        for (String r : REQS) {
            jdbc.update("DELETE FROM wcl_adv.adv_sp_request_log WHERE request_id = ?", r);
        }
    }

    @Test
    void updateAndReplay() {
        String req = rid();
        UpdateRegistrationsResult a = sp.updateRegistrations(req, "ADV10001",
                new UpdateRegistrationsRequest("S65", "NY NJ", "ADVADM01"));
        assertThat(a.result().code()).isEqualTo("0000");
        assertThat(a.status()).isEqualTo("ACTIVE");
        assertThat(a.registrations()).isEqualTo("S65");
        assertThat(a.states()).isEqualTo("NY NJ");
        UpdateRegistrationsResult again = sp.updateRegistrations(req, "ADV10001",
                new UpdateRegistrationsRequest("S7", "CA", "ADVADM01"));
        assertThat(again.registrations()).isEqualTo("S65");
        assertThat(again.states()).isEqualTo("NY NJ");
    }

    @Test
    void clearingRegistrationsMakesPending() {
        UpdateRegistrationsResult a = sp.updateRegistrations(rid(), "ADV10001",
                new UpdateRegistrationsRequest("", "", "ADVADM01"));
        assertThat(a.result().code()).isEqualTo("0000");
        assertThat(a.status()).isEqualTo("PENDING");
    }

    @Test
    void rejectsUnknownAndBadRegistration() {
        assertThatThrownBy(() -> sp.updateRegistrations(rid(), "ADV19999",
                new UpdateRegistrationsRequest("S7", "NY", "ADVADM01")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1404");
        assertThatThrownBy(() -> sp.updateRegistrations(rid(), "ADV10001",
                new UpdateRegistrationsRequest("S9", "NY", "ADVADM01")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1001");
    }
}
