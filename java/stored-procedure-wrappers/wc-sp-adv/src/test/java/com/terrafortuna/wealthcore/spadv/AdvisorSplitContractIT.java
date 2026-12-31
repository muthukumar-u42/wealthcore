/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.SplitAgreementRequest;
import com.terrafortuna.wealthcore.spclient.SplitAgreementResult;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/** Contract test for ADVSP004. Removes the agreements it writes. Runs only when WC_PG_URL is set. */
class AdvisorSplitContractIT {
    static AdvisorSpClient sp;
    static JdbcTemplate jdbc;
    static final List<String> REQS = new ArrayList<>();

    static String rid() {
        String r = UUID.randomUUID().toString();
        REQS.add(r);
        return r;
    }

    static SplitAgreementRequest req(String id, String rep, String from, String legs, String approved,
            String branch, String compliance, String finance) {
        return new SplitAgreementRequest(id, rep, from, "", "20260402", legs, approved, branch,
                compliance, finance, "ADVADM01");
    }

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        jdbc = new JdbcTemplate(new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl")));
        sp = new AdvisorSpClient(jdbc, "wcl_adv");
        cleanupRows();
    }

    @AfterAll
    static void restore() {
        if (jdbc == null) {
            return;
        }
        cleanupRows();
        for (String r : REQS) {
            jdbc.update("DELETE FROM wcl_adv.adv_sp_request_log WHERE request_id = ?", r);
        }
    }

    static void cleanupRows() {
        jdbc.update("DELETE FROM wcl_adv.adv_split_leg WHERE advisor_id LIKE 'SPL-T%'");
        jdbc.update("DELETE FROM wcl_adv.adv_split_agreement WHERE agreement_id LIKE 'SPL-T%'");
        jdbc.update("DELETE FROM wcl_adv.adv_sp_request_log WHERE request_id LIKE 'advsp004%'");
    }

    @Test
    void submitReplayAndCloseEarlier() {
        String req = rid();
        SplitAgreementResult a = sp.submitSplit(req, req("SPL-T001", "R9000101", "20260410",
                "ADV10001:P:60.0000;ADV10002:S:40.0000", "ADV10001 ADV10002", "Y", "N", "N"));
        assertThat(a.result().code()).isEqualTo("0000");
        assertThat(a.agreementId()).isEqualTo("SPL-T001");
        assertThat(a.status()).isEqualTo("ACTIVE");
        SplitAgreementResult again = sp.submitSplit(req, req("SPL-T001", "R9000101", "20260410",
                "ADV10001:P:50;ADV10002:S:50", "ADV10001 ADV10002", "Y", "N", "N"));
        assertThat(again.result().code()).isEqualTo("0000");
        String pct = jdbc.queryForObject(
                "SELECT pct FROM wcl_adv.adv_split_leg WHERE advisor_id = 'SPL-T001:ADV10001'", String.class);
        assertThat(pct.trim()).isEqualTo("60.0000");

        SplitAgreementResult later = sp.submitSplit(rid(), req("SPL-T005", "R9000101", "20260501",
                "ADV10001:P:70;ADV10002:S:30", "ADV10001 ADV10002", "Y", "N", "N"));
        assertThat(later.result().code()).isEqualTo("0000");
        String closed = jdbc.queryForObject(
                "SELECT eff_to::text FROM wcl_adv.adv_split_agreement WHERE agreement_id = 'SPL-T001'",
                String.class);
        assertThat(closed).isEqualTo("2026-04-30");
    }

    @Test
    void rejectsBadSumMissingApprovalAndRetro() {
        assertThatThrownBy(() -> sp.submitSplit(rid(), req("SPL-T002", "R9000102", "20260410",
                "ADV10001:P:60;ADV10002:S:30", "ADV10001 ADV10002", "Y", "N", "N")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1001");
        assertThatThrownBy(() -> sp.submitSplit(rid(), req("SPL-T003", "R9000102", "20260410",
                "ADV10001:P:60;ADV10002:S:40", "ADV10001", "Y", "N", "N")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1032");
        assertThatThrownBy(() -> sp.submitSplit(rid(), req("SPL-T004", "R9000103", "20260401",
                "ADV10001:P:60;ADV10002:S:40", "ADV10001 ADV10002", "Y", "N", "N")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1032");
    }
}
