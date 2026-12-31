/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.CreateAdvisorRequest;
import com.terrafortuna.wealthcore.spclient.CreateAdvisorResult;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * Contract test against PostgreSQL 16 CALL wcl_adv.advsp001 -> wc-spbridge -> GnuCOBOL ADVSP001.
 * Advisors created here use CRD numbers CRDITADV* and are removed at the end. Runs only when WC_PG_URL is set.
 */
class AdvisorSpContractIT {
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
        cleanup();
    }

    @AfterAll
    static void cleanup() {
        if (jdbc == null) {
            return;
        }
        jdbc.update("DELETE FROM wcl_adv.adv_advisor WHERE crd_no LIKE 'CRDITADV%' OR advisor_id IN ('ADV19001','ADV19002')");
        for (String r : REQS) {
            jdbc.update("DELETE FROM wcl_adv.adv_sp_request_log WHERE request_id = ?", r);
        }
    }

    @Test
    void createAssignsNextIdAndReplays() {
        String req = rid();
        CreateAdvisorRequest in = new CreateAdvisorRequest("", "ADVISOR IT (SYNTHETIC)", "CRDITADV1",
                "20260401", "BR0101", "S7 S66", "NY NJ", "ADVADM01");
        CreateAdvisorResult a = sp.createAdvisor(req, in);
        assertThat(a.result().code()).isEqualTo("0000");
        assertThat(a.advisorId()).startsWith("ADV");
        assertThat(a.status()).isEqualTo("ACTIVE");
        CreateAdvisorResult again = sp.createAdvisor(req, in);
        assertThat(again.advisorId()).isEqualTo(a.advisorId());
        assertThat(again.result().code()).isEqualTo("0000");
        Integer n = jdbc.queryForObject(
                "SELECT COUNT(*) FROM wcl_adv.adv_advisor WHERE crd_no = 'CRDITADV1'", Integer.class);
        assertThat(n).isEqualTo(1);
    }

    @Test
    void pendingWithoutRegistration() {
        CreateAdvisorResult a = sp.createAdvisor(rid(), new CreateAdvisorRequest("ADV19001",
                "ADVISOR PENDING IT", "CRDITADV2", "20260228", "BR0202", "", "CA", "ADVADM01"));
        assertThat(a.result().code()).isEqualTo("0000");
        assertThat(a.advisorId()).isEqualTo("ADV19001");
        assertThat(a.status()).isEqualTo("PENDING");
    }

    @Test
    void rejectsDuplicateAndBadId() {
        assertThatThrownBy(() -> sp.createAdvisor(rid(), new CreateAdvisorRequest("ADV10001",
                "ADVISOR DUP", "", "", "BR0101", "S7", "", "ADVADM01")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1007");
        assertThatThrownBy(() -> sp.createAdvisor(rid(), new CreateAdvisorRequest("XX10009",
                "ADVISOR BAD", "", "", "BR0101", "S7", "", "ADVADM01")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1001");
    }
}
