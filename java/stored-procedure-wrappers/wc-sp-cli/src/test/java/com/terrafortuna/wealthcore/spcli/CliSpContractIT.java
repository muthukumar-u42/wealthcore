/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcli;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.ClientSpClient;
import com.terrafortuna.wealthcore.spclient.OpenAccountRequest;
import java.util.UUID;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * Contract test (JV-SP-03): PostgreSQL 16 CALL wcl_cli.clisp002/006 -> wc-spbridge -> GnuCOBOL (CLIU1020 for the
 * verification digit). Runs only when WC_PG_URL is set (database/postgres/setup.sh done, SPs compiled with
 * runtime/wcbuild.py). Accounts it opens come from the SP range AC50000001+ and stay in the local database.
 */
class CliSpContractIT {
    static ClientSpClient sp;
    static JdbcTemplate jdbc;

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        var ds = new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl"));
        jdbc = new JdbcTemplate(ds);
        sp = new ClientSpClient(jdbc, "wcl_cli");
    }

    static String rid() {
        return UUID.randomUUID().toString();
    }

    @Test
    void cliEx1VerificationDigits() {
        assertThat(sp.account(rid(), "AC00004417", "2").display()).isEqualTo("AC00004417-2");
        assertThat(sp.account(rid(), "AC00006120", null).checkDigit()).isEqualTo("0");
        assertThat(sp.account(rid(), "AC00003388", null).checkDigit()).isEqualTo("6");
        assertThatThrownBy(() -> sp.account(rid(), "AC00004417", "3"))
                .isInstanceOf(WcException.BusinessRule.class)
                .hasMessageContaining("CLI-BR-001");
    }

    @Test
    void gs11FrozenAccountBlocksBothSides() {
        var a = sp.account(rid(), "AC00009001", null);
        assertThat(a.restrictions()).contains("RST-OFAC");
        assertThat(a.buyBlocked()).isTrue();
        assertThat(a.sellBlocked()).isTrue();
        assertThatThrownBy(() -> sp.openAccount(rid(),
                new OpenAccountRequest("CL00003090", "CA", "ADV10001", "", "FIFO", "", "{}")))
                .isInstanceOf(WcException.BusinessRule.class)
                .hasMessageContaining("CLI-BR-021");
    }

    @Test
    void gs10OpenAccountIsIdempotentAndVisibleInCli() {
        String id = rid();
        var req = new OpenAccountRequest("CL00002201", "CA", "ADV10001", "", "FIFO", "", "{\"objective\":\"GROWTH\"}");
        var first = sp.openAccount(id, req);
        var replay = sp.openAccount(id, req);
        assertThat(first.accountNo()).startsWith("AC5").hasSize(10);
        assertThat(first.status()).isEqualTo("OPEN");
        assertThat(replay.accountNo()).isEqualTo(first.accountNo());
        var info = sp.account(rid(), first.accountNo(), first.checkDigit());
        assertThat(info.clientId()).isEqualTo("CL00002201");
        assertThat(info.buyBlocked()).isFalse();
    }

    @Test
    void gs12MarginRejectedForLowLiquidNetWorth() {
        assertThatThrownBy(() -> sp.openAccount(rid(),
                new OpenAccountRequest("CL00003095", "MG", "ADV10001", "", "FIFO", "20260310", "{}")))
                .isInstanceOf(WcException.BusinessRule.class)
                .hasMessageContaining("CLI-BR-005 LIQUID NET WORTH BELOW 25000");
    }

    @Test
    void cipPendingClientGetsPendingAccountWithRstCip() {
        var r = sp.openAccount(rid(), new OpenAccountRequest("CL00003096", "CA", "ADV10002", "", "", "", "{}"));
        assertThat(r.status()).isEqualTo("PENDING");
        var info = sp.account(rid(), r.accountNo(), null);
        assertThat(info.restrictions()).contains("RST-CIP");
        assertThat(info.buyBlocked()).isTrue();
    }

    @Test
    void advisoryNeedsKnownFeeSchedule() {
        assertThatThrownBy(() -> sp.openAccount(rid(),
                new OpenAccountRequest("CL00003001", "AD", "ADV10002", "NOSUCH01", "", "", "{}")))
                .isInstanceOf(WcException.BusinessRule.class)
                .hasMessageContaining("CLI-BR-006");
        var ok = sp.openAccount(rid(), new OpenAccountRequest("CL00003001", "AD", "ADV10002", "EQ-STD-0", "", "", "{}"));
        assertThat(ok.status()).isEqualTo("OPEN");
    }

    static final String RST_ACCT = "AC00006120";

    @AfterAll
    static void dropRestrictions() {
        if (jdbc != null) {
            // AC00006120 carries no restriction in the golden seed
            jdbc.update("DELETE FROM wcl_cli.cli_restriction WHERE account_no = ?", RST_ACCT);
        }
    }

    @Test
    void cl04RestrictionLifecycleDrivesTradingBlocks() {
        dropRestrictions();
        var add = sp.restriction(rid(), RST_ACCT, "A", "RST-LEGL", "COURT ORDER 2026-117", null, "CSV01");
        assertThat(add.restrictionId()).isEqualTo(RST_ACCT + "RST-LEGL");
        assertThat(add.active()).containsExactly("RST-LEGL");
        var info = sp.account(rid(), RST_ACCT, null);
        assertThat(info.restrictions()).contains("RST-LEGL");
        assertThat(info.buyBlocked()).isTrue();
        assertThat(info.sellBlocked()).isTrue();
        assertThat(jdbc.queryForObject("SELECT reason FROM wcl_cli.cli_restriction WHERE restriction_id = ?",
                String.class, RST_ACCT + "RST-LEGL")).endsWith("(BY CSV01)");

        assertThatThrownBy(() -> sp.restriction(rid(), RST_ACCT, "A", "RST-LEGL", "AGAIN", null, "CSV01"))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("ALREADY ACTIVE");
        assertThatThrownBy(() -> sp.restriction(rid(), RST_ACCT, "A", "RST-PDT", "X", null, "CSV01"))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("CLI-BR-030");

        String req = rid();
        var lift = sp.restriction(req, RST_ACCT, "R", "RST-LEGL", null, null, "CSV02");
        assertThat(lift.active()).doesNotContain("RST-LEGL");
        assertThat(sp.restriction(req, RST_ACCT, "R", "RST-LEGL", null, null, "CSV02").result().code())
                .as("replay of the same request id").isEqualTo("0000");
        assertThatThrownBy(() -> sp.restriction(rid(), RST_ACCT, "R", "RST-LEGL", null, null, "CSV02"))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NOT ACTIVE");
        assertThat(sp.account(rid(), RST_ACCT, null).buyBlocked()).isFalse();
    }

    @Test
    void cl04FiveSlotLimit() {
        dropRestrictions();
        jdbc.update("INSERT INTO wcl_cli.cli_restriction (restriction_id, account_no, code, eff_from, eff_to, reason,"
                + " upd_seq) VALUES (?, ?, 'RST-KYC', CURRENT_DATE, DATE '9999-12-31', 'IT KYC HOLD', 1)",
                RST_ACCT + "RST-KYC", RST_ACCT);
        for (String c : new String[] {"RST-OFAC", "RST-LEGL", "RST-FRZE", "RST-DECD"}) {
            sp.restriction(rid(), RST_ACCT, "A", c, "IT SLOT " + c, "20991231", "CSV01");
        }
        assertThatThrownBy(() -> sp.restriction(rid(), RST_ACCT, "A", "RST-ESCH", "IT SLOT 6", null, "CSV01"))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("5");
        dropRestrictions();
    }

    @Test
    void cl08ClosureLifecycle() {
        var opened = sp.openAccount(rid(),
                new OpenAccountRequest("CL00002201", "CA", "ADV10001", "", "FIFO", "", "{\"objective\":\"INCOME\"}"));
        String acct = opened.accountNo();
        assertThatThrownBy(() -> sp.closure(rid(), acct, true, false, "CSV01"))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("ONLY A CLOSING ACCOUNT");
        assertThat(sp.closure(rid(), acct, false, false, "CSV01").status()).isEqualTo("CLOSING");
        assertThat(sp.account(rid(), acct, null).buyBlocked()).as("CLI-BR-031 only OPEN trades").isTrue();

        jdbc.update("INSERT INTO wcl_stl.stl_fail (instr_id, side, qty, amount, fail_date, age, reason, status,"
                + " account_no, upd_seq) VALUES (?, 'FTD', 10, 1000, CURRENT_DATE, 1, 'INSF', 'O', ?, 1)",
                "IT" + acct, acct);
        try {
            assertThatThrownBy(() -> sp.closure(rid(), acct, true, false, "CSV02"))
                    .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("FAILS(1)");
        } finally {
            jdbc.update("DELETE FROM wcl_stl.stl_fail WHERE instr_id = ?", "IT" + acct);
        }
        assertThat(sp.closure(rid(), acct, true, false, "CSV02").status()).isEqualTo("CLOSED");
        assertThatThrownBy(() -> sp.closure(rid(), acct, false, false, "CSV01"))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("ALREADY CLOSED");
    }

    @Test
    void cl08BlockersListed() {
        assertThatThrownBy(() -> sp.closure(rid(), "AC00004417", false, false, "CSV01"))
                .isInstanceOf(WcException.BusinessRule.class)
                .hasMessageContaining("CASH(60000.00)").hasMessageContaining("ORDERS(");
        assertThatThrownBy(() -> sp.closure(rid(), "AC00004417", false, true, "CSV01"))
                .as("final check waives the cash blocker only")
                .isInstanceOf(WcException.BusinessRule.class)
                .hasMessageNotContaining("CASH").hasMessageContaining("ORDERS(");
        assertThat(sp.account(rid(), "AC00004417", null).status()).isEqualTo("OPEN");
    }
}
