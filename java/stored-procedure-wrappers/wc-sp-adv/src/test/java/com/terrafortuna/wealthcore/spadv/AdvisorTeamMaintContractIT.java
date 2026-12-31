/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.TeamMaintRequest;
import com.terrafortuna.wealthcore.spclient.TeamMaintResult;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/** Contract test for ADVSP003. Removes the teams, rep codes and members it writes. Runs only when WC_PG_URL is set. */
class AdvisorTeamMaintContractIT {
    static AdvisorSpClient sp;
    static JdbcTemplate jdbc;
    static final List<String> REQS = new ArrayList<>();

    static String rid() {
        String r = UUID.randomUUID().toString();
        REQS.add(r);
        return r;
    }

    static TeamMaintRequest team(String id, String name) {
        return new TeamMaintRequest("T", "", "", "", "", id, name, "", "", "ADVADM01");
    }

    static TeamMaintRequest rep(String code, String type, String owner) {
        return new TeamMaintRequest("R", code, type, owner, "BR0101", "", "", "", "", "ADVADM01");
    }

    static TeamMaintRequest member(String team, String advisor, String pct) {
        return new TeamMaintRequest("M", "", "", "", "", team, "", advisor, pct, "ADVADM01");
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
        jdbc.update("DELETE FROM wcl_adv.adv_team_member WHERE team_member_id LIKE 'TEAM9%'");
        jdbc.update("DELETE FROM wcl_adv.adv_rep_code WHERE rep_code_id LIKE 'R9%'");
        jdbc.update("DELETE FROM wcl_adv.adv_team WHERE team_id LIKE 'TEAM9%'");
    }

    @Test
    void teamRepCodeAndMembers() {
        TeamMaintResult t = sp.maintainTeam(rid(), team("TEAM9001", "TEST TEAM"));
        assertThat(t.result().code()).isEqualTo("0000");
        assertThat(t.resultId()).isEqualTo("TEAM9001");
        assertThat(t.status()).isEqualTo("ACTIVE");

        TeamMaintResult ra = sp.maintainTeam(rid(), rep("R9000101", "A", "ADV10001"));
        assertThat(ra.result().code()).isEqualTo("0000");
        TeamMaintResult rt = sp.maintainTeam(rid(), rep("R9000T01", "T", "TEAM9001"));
        assertThat(rt.result().code()).isEqualTo("0000");

        TeamMaintResult m1 = sp.maintainTeam(rid(), member("TEAM9001", "ADV10001", "60"));
        assertThat(m1.result().code()).isEqualTo("0000");
        assertThat(m1.resultId()).isEqualTo("TEAM9001-ADV10001");

        assertThatThrownBy(() -> sp.maintainTeam(rid(), member("TEAM9001", "ADV10002", "50")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1009");

        TeamMaintResult m2 = sp.maintainTeam(rid(), member("TEAM9001", "ADV10002", "40"));
        assertThat(m2.result().code()).isEqualTo("0000");
    }

    @Test
    void replayDoesNotChangeTheTeam() {
        String req = rid();
        sp.maintainTeam(req, team("TEAM9002", "FIRST NAME"));
        TeamMaintResult again = sp.maintainTeam(req, team("TEAM9002", "SECOND NAME"));
        assertThat(again.result().code()).isEqualTo("0000");
        String name = jdbc.queryForObject(
                "SELECT payload->>'name' FROM wcl_adv.adv_team WHERE team_id = 'TEAM9002'", String.class);
        assertThat(name).isEqualTo("FIRST NAME");
    }

    @Test
    void rejectsBadActionAndMissingOwner() {
        assertThatThrownBy(() -> sp.maintainTeam(rid(),
                new TeamMaintRequest("Z", "", "", "", "", "", "", "", "", "ADVADM01")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1001");
        assertThatThrownBy(() -> sp.maintainTeam(rid(), rep("R9000999", "A", "ADV19999")))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException) e).result().code())
                .isEqualTo("1404");
    }
}
