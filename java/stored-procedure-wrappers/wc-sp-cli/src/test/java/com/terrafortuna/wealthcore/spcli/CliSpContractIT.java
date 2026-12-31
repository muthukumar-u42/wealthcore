/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcli;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.ClientSpClient;
import com.terrafortuna.wealthcore.spclient.BeneficiaryRequest;
import com.terrafortuna.wealthcore.spclient.CreateClientRequest;
import com.terrafortuna.wealthcore.spclient.OpenAccountRequest;
import com.terrafortuna.wealthcore.spclient.ProfileUpdateRequest;
import com.terrafortuna.wealthcore.spclient.SsiRequest;
import java.util.UUID;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * Contract test (JV-SP-03): PostgreSQL 16 CALL wcl_cli.clisp002/006 -> wc-spbridge -> GnuCOBOL (CLIU1020 for the
 * verification digit). Runs only when WC_PG_URL is set (database/postgres/setup.sh done, SPs compiled with
 * runtime/wcbuild.py). Accounts it opens come from the SP range AC50000001+; they are removed afterwards so the
 * CLI online tests (tests/apps/cli/test_clionl.py) still see the seed accounts only.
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

    @AfterAll
    static void dropOpenedAccounts() {
        if (jdbc != null) {
            String opened = "SELECT account_no FROM wcl_cli.cli_sp_request_log WHERE sp_name = 'CLISP002'"
                    + " AND result_code = '0000' AND account_no LIKE 'AC5%'";
            jdbc.update("DELETE FROM wcl_cli.cli_account_sync WHERE account_no IN (" + opened + ")");
            jdbc.update("DELETE FROM wcl_cli.cli_restriction WHERE account_no IN (" + opened + ")");
            jdbc.update("DELETE FROM wcl_cli.cli_sp_request_log WHERE account_no IN (" + opened + ")");
            jdbc.update("DELETE FROM wcl_cli.cli_account WHERE account_no IN (" + opened + ")");
            jdbc.update("DELETE FROM wcl_cli.cli_sp_request_log WHERE sp_name = 'CLISP002'");
        }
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
        // the test needs one working order on AC00004417; the PG seed carries no orders, so add one when missing
        boolean added = jdbc.queryForObject("SELECT COUNT(*) FROM wcl_ord.ord_order WHERE account_no = 'AC00004417'"
                + " AND status IN ('NW', 'SA', 'RT', 'PF')", Integer.class) == 0;
        if (added) {
            jdbc.update("INSERT INTO wcl_ord.ord_order (order_id, account_no, side, security_id, qty, order_type,"
                    + " tif, status, entered_by, channel, upd_seq) VALUES ('ITCL08000000001', 'AC00004417', 'B',"
                    + " 'US0000000001', 10, 'MKT', 'DAY', 'NW', 'ITCL08', 'IT', 1)");
        }
        try {
            blockersListed();
        } finally {
            if (added) {
                jdbc.update("DELETE FROM wcl_ord.ord_order WHERE order_id = 'ITCL08000000001'");
            }
        }
    }

    void blockersListed() {
        assertThatThrownBy(() -> sp.closure(rid(), "AC00004417", false, false, "CSV01"))
                .isInstanceOf(WcException.BusinessRule.class)
                .hasMessageContaining("CASH(60000.00)").hasMessageContaining("ORDERS(");
        assertThatThrownBy(() -> sp.closure(rid(), "AC00004417", false, true, "CSV01"))
                .as("final check waives the cash blocker only")
                .isInstanceOf(WcException.BusinessRule.class)
                .hasMessageNotContaining("CASH").hasMessageContaining("ORDERS(");
        assertThat(sp.account(rid(), "AC00004417", null).status()).isEqualTo("OPEN");
    }

    static final String PROF_CLIENT = "CL00003002";
    static final String MARGIN_CLIENT = "CL00003020";

    static ProfileUpdateRequest prof(String obj, String tol, String hor, String liq, String lnw) {
        return new ProfileUpdateRequest(obj, tol, hor, liq, lnw, null, null, null, "CSV01");
    }

    @AfterAll
    static void restoreProfiles() {
        if (jdbc == null) {
            return;
        }
        // put the seed rows back (golden data) and drop the events / request log rows this test wrote
        jdbc.update("UPDATE wcl_cli.cli_account SET risk_tolerance = 3, objective = 'GROWTH', time_horizon = 10,"
                + " liquidity_need = 'LOW', profile_date = DATE '2025-06-01' WHERE client_id = ?", PROF_CLIENT);
        jdbc.update("UPDATE wcl_cli.cli_account SET risk_tolerance = 4, objective = 'GROWTH', time_horizon = 10,"
                + " liquidity_need = 'LOW', profile_date = DATE '2025-06-01' WHERE client_id = ?", MARGIN_CLIENT);
        jdbc.update("UPDATE wcl_cli.cli_client SET risk_rating = 'LOW', pep_flag = 'N', w9_status = 'CERT'"
                + " WHERE client_id = ?", PROF_CLIENT);
        // the seed leaves objective / horizon / liquidity empty on the client profile
        jdbc.update("UPDATE wcl_cli.cli_invest_profile SET objective = NULL, time_horizon = NULL,"
                + " liquidity_need = NULL, risk_tolerance = 3, liquid_net_worth = 120000"
                + " WHERE invest_profile_id = ?", PROF_CLIENT);
        jdbc.update("UPDATE wcl_cli.cli_invest_profile SET objective = NULL, time_horizon = NULL,"
                + " liquidity_need = NULL, risk_tolerance = 4, liquid_net_worth = 300000"
                + " WHERE invest_profile_id = ?", MARGIN_CLIENT);
        jdbc.update("DELETE FROM wcl_cli.cli_kyc_event WHERE payload ->> 'source' = 'CLISP003'");
    }

    @Test
    void cl06ProfileUpdatePropagatesAndReplays() {
        var before = jdbc.queryForMap("SELECT objective, risk_tolerance, liquid_net_worth FROM"
                + " wcl_cli.cli_invest_profile WHERE invest_profile_id = ?", PROF_CLIENT);
        String req = rid();
        var r = sp.updateProfile(req, PROF_CLIENT, prof("balanced", "4", "8", "med", "150,000.50"));
        assertThat(r.result().code()).isEqualTo("0000");
        assertThat(r.objective()).isEqualTo("BALANCED");
        assertThat(r.riskTolerance()).isEqualTo("4");
        assertThat(r.timeHorizon()).isEqualTo("08");
        assertThat(r.liquidityNeed()).isEqualTo("MED");
        assertThat(r.liquidNetWorth()).isEqualTo("150000.50");
        assertThat(r.accountCount()).isGreaterThanOrEqualTo(1);
        assertThat(jdbc.queryForObject("SELECT objective FROM wcl_cli.cli_account WHERE client_id = ?"
                + " AND status <> 'CLOSED' LIMIT 1", String.class, PROF_CLIENT)).isEqualTo("BALANCED");
        assertThat(jdbc.queryForObject("SELECT CAST(profile_date AS CHAR(10)) FROM wcl_cli.cli_account"
                + " WHERE client_id = ? LIMIT 1", String.class, PROF_CLIENT)).isEqualTo(r.profileDate());
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM wcl_cli.cli_kyc_event WHERE payload ->> 'request_id'"
                + " = ?", Integer.class, req)).isEqualTo(1);
        // WC-SP-004: the same request id returns the first result without a second event
        var again = sp.updateProfile(req, PROF_CLIENT, prof("GROWTH", null, null, null, null));
        assertThat(again.objective()).isEqualTo("BALANCED");
        assertThat(again.changeCount()).isEqualTo(r.changeCount());
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM wcl_cli.cli_kyc_event WHERE payload ->> 'request_id'"
                + " = ?", Integer.class, req)).isEqualTo(1);
        // a save without changes refreshes the profile date (CLI-BR-024)
        var refresh = sp.updateProfile(rid(), PROF_CLIENT, prof(null, null, null, null, null));
        assertThat(refresh.changeCount()).isZero();
        assertThat(refresh.result().message()).contains("REFRESHED");
        assertThat(before).isNotNull();
    }

    @Test
    void cl06ProfileValidationAndMarginGuard() {
        assertThatThrownBy(() -> sp.updateProfile(rid(), PROF_CLIENT, prof(null, "9", null, null, null)))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("RISK TOLERANCE");
        assertThatThrownBy(() -> sp.updateProfile(rid(), PROF_CLIENT, prof(null, null, null, null, "12.345")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("LIQUID NET WORTH");
        assertThatThrownBy(() -> sp.updateProfile(rid(), "CL99999999", prof("GROWTH", null, null, null, null)))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NOT FOUND");
        assertThatThrownBy(() -> sp.updateProfile(rid(), MARGIN_CLIENT, prof(null, "2", null, null, null)))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("CLI-BR-005");
        assertThat(jdbc.queryForObject("SELECT risk_tolerance FROM wcl_cli.cli_account WHERE client_id = ?",
                Integer.class, MARGIN_CLIENT)).isEqualTo(4);
        // a margin profile that keeps CLI-BR-005 is accepted; an unknown horizon keeps the account horizon
        var ok = sp.updateProfile(rid(), MARGIN_CLIENT, prof("INCOME", "3", null, "HIGH", "30000"));
        assertThat(ok.result().code()).isEqualTo("0000");
        assertThat(jdbc.queryForObject("SELECT time_horizon FROM wcl_cli.cli_account WHERE client_id = ?",
                Integer.class, MARGIN_CLIENT)).isEqualTo(10);
    }

    static SsiRequest ssi(String scope, String acct, String client, String cls, String method, String dtc,
            String maker, String checker, String cb) {
        return new SsiRequest(scope, acct, client, cls, method, dtc, "021000021", "12345678", "SYNTH BENEFICIARY",
                maker, checker, cb);
    }

    @AfterAll
    static void dropSsis() {
        if (jdbc != null) {
            jdbc.update("DELETE FROM wcl_cli.cli_ssi");
            jdbc.update("DELETE FROM wcl_cli.cli_sp_request_log WHERE sp_name = 'CLISP004'");
        }
    }

    @Test
    void cl05AddSsiReplaceKeepsHistoryAndReplays() {
        String req = rid();
        var a = sp.addSsi(req, ssi("A", "AC00004417", null, "EQ", "DTC", "0947", "OPSANL01", "OPSSUP01", "Y"));
        assertThat(a.ssiId()).isEqualTo("SIA00004417E");
        assertThat(a.replacedSsiId()).isEmpty();
        assertThat(a.clientId()).isEqualTo("CL00002201");
        var b = sp.addSsi(rid(), ssi("A", "AC00004417", null, "EQ", "DVP", "0123", "OPSANL01", "OPSSUP01", "Y"));
        assertThat(b.replacedSsiId()).isEqualTo("SIA00004417E");
        assertThat(jdbc.queryForObject("SELECT payload ->> 'method' FROM wcl_cli.cli_ssi WHERE ssi_id = ?",
                String.class, "SIA00004417E")).isEqualTo("DVP");
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM wcl_cli.cli_ssi WHERE ssi_id LIKE 'SIA00004417E-%'"
                + " AND payload ->> 'status' = 'REPLACED'", Integer.class)).isEqualTo(1);
        // another asset class is a separate SSI
        var f = sp.addSsi(rid(), ssi("A", "AC00004417", null, "FI", "FED", null, "OPSANL01", "OPSSUP01", "Y"));
        assertThat(f.ssiId()).isEqualTo("SIA00004417F");
        // WC-SP-004 replay returns the first result
        var again = sp.addSsi(req, ssi("A", "AC00004417", null, "EQ", "DTC", "0947", "OPSANL01", "OPSSUP01", "Y"));
        assertThat(again.ssiId()).isEqualTo("SIA00004417E");
        assertThat(again.result().message()).contains("ADDED");
        var c = sp.addSsi(rid(), ssi("C", null, "CL00003001", "ALL", "WIRE", null, "OPSANL01", "OPSSUP01", "Y"));
        assertThat(c.ssiId()).isEqualTo("SIC00003001A");
        assertThat(c.accountNo()).isEmpty();
    }

    @Test
    void cl05SsiControls() {
        assertThatThrownBy(() -> sp.addSsi(rid(),
                ssi("A", "AC00004417", null, "EQ", "DTC", "0947", "OPSANL01", "OPSANL01", "Y")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("MUST DIFFER");
        assertThatThrownBy(() -> sp.addSsi(rid(),
                ssi("A", "AC00004417", null, "EQ", "DTC", "0947", "OPSANL01", "OPSSUP01", "N")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("STL-BR-012");
        assertThatThrownBy(() -> sp.addSsi(rid(),
                ssi("A", "AC00004417", null, "EQ", "DVP", null, "OPSANL01", "OPSSUP01", "Y")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("DTC PARTICIPANT");
        assertThatThrownBy(() -> sp.addSsi(rid(),
                ssi("A", "AC00009001", null, "EQ", "DTC", "0947", "OPSANL01", "OPSSUP01", "Y")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("RST-OFAC");
        assertThatThrownBy(() -> sp.addSsi(rid(),
                ssi("A", "AC99999999", null, "EQ", "DTC", "0947", "OPSANL01", "OPSSUP01", "Y")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NOT FOUND");
    }

    @AfterAll
    static void restoreKyc() {
        if (jdbc == null) {
            return;
        }
        jdbc.update("DELETE FROM wcl_cli.cli_restriction WHERE restriction_id IN ('AC00009010RST-OFAC',"
                + " 'AC00009012RST-KYC')");
        jdbc.update("UPDATE wcl_cli.cli_account SET status = 'OPEN' WHERE client_id = 'CL00003010'");
        jdbc.update("DELETE FROM wcl_cli.cli_kyc_event WHERE payload ->> 'source' = 'CLISP005'");
        jdbc.update("DELETE FROM wcl_cli.cli_sp_request_log WHERE sp_name = 'CLISP005'");
    }

    @Test
    void kycCipDocumentaryVerificationOpensPendingAccounts() {
        var opened = sp.openAccount(rid(), new OpenAccountRequest("CL00003096", "CA", "ADV10002", "", "", "", "{}"));
        assertThat(opened.status()).isEqualTo("PENDING");
        String req = rid();
        var r = sp.recordKyc(req, "CL00003096", "CV", null, "CMPAML01", "documents received");
        assertThat(r.cipStatus()).isEqualTo("VER");
        assertThat(r.liftedCount()).isGreaterThanOrEqualTo(1);
        assertThat(r.accountsChangedCount()).isGreaterThanOrEqualTo(1);
        assertThat(sp.account(rid(), opened.accountNo(), null).status()).isEqualTo("OPEN");
        assertThat(sp.account(rid(), opened.accountNo(), null).restrictions()).doesNotContain("RST-CIP");
        // replay returns the same event
        assertThat(sp.recordKyc(req, "CL00003096", "CV", null, "CMPAML01", null).eventId()).isEqualTo(r.eventId());
        assertThatThrownBy(() -> sp.recordKyc(rid(), "CL00003096", "CV", null, "CMPAML01", null))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NOT AWAITING");
        // put the client back to CIP pending: cipPendingClientGetsPendingAccountWithRstCip depends on it
        jdbc.update("UPDATE wcl_cli.cli_client SET cip_status = 'PEND' WHERE client_id = 'CL00003096'");
    }

    @Test
    void kycReviewLiftsRstKycAndSetsNextReview() {
        String acct = jdbc.queryForObject("SELECT account_no FROM wcl_cli.cli_account WHERE client_id = 'CL00003012'"
                + " ORDER BY account_no LIMIT 1", String.class);
        jdbc.update("INSERT INTO wcl_cli.cli_restriction (restriction_id, account_no, code, reason, eff_from, eff_to)"
                + " VALUES (?, ?, 'RST-KYC', 'KYC OVERDUE', DATE '2026-01-01', DATE '9999-12-31')"
                + " ON CONFLICT ON CONSTRAINT cli_restriction_pk DO UPDATE SET eff_to = DATE '9999-12-31'",
                acct + "RST-KYC", acct);
        var r = sp.recordKyc(rid(), "CL00003012", "kr", null, "OPS01", "periodic review");
        assertThat(r.liftedCount()).isEqualTo(1);
        assertThat(jdbc.queryForObject("SELECT eff_to < CURRENT_DATE FROM wcl_cli.cli_restriction"
                + " WHERE restriction_id = ?", Boolean.class, acct + "RST-KYC")).isTrue();
        // Measure from the date CLISP005 stored, not the Java session CURRENT_DATE.
        // The JDBC session timezone is Asia/Kolkata, while the stored-procedure
        // connection uses the database timezone Etc/UTC, so between 00:00 and
        // 05:30 IST the two CURRENT_DATE values differ by one day and AGE
        // reports 35 months instead of 36.
        int months = jdbc.queryForObject("SELECT (EXTRACT(YEAR FROM AGE(CAST(? AS DATE), CAST(payload->>'date' AS DATE))) * 12"
                + " + EXTRACT(MONTH FROM AGE(CAST(? AS DATE), CAST(payload->>'date' AS DATE))))::int"
                + " FROM wcl_cli.cli_kyc_event WHERE kyc_event_id = ?", Integer.class,
                r.nextReview(), r.nextReview(), r.eventId());
        String rating = jdbc.queryForObject("SELECT TRIM(risk_rating) FROM wcl_cli.cli_client WHERE client_id ="
                + " 'CL00003012'", String.class);
        assertThat(months).isEqualTo("HIGH".equals(rating) ? 12 : "MED".equals(rating) ? 24 : 36);
    }

    @Test
    void kycAmlDecisionAndValidation() {
        var f = sp.recordKyc(rid(), "CL00003010", "AD", "F", "CMPAML01", "false positive");
        assertThat(f.result().message()).contains("FALSE POSITIVE");
        var t = sp.recordKyc(rid(), "CL00003010", "AD", "T", "CMPAML01", "true match");
        assertThat(t.accountsChangedCount()).isGreaterThanOrEqualTo(1);
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM wcl_cli.cli_restriction r JOIN wcl_cli.cli_account a"
                + " ON a.account_no = r.account_no WHERE a.client_id = 'CL00003010' AND r.code = 'RST-OFAC'"
                + " AND r.eff_to >= CURRENT_DATE", Integer.class)).isGreaterThanOrEqualTo(1);
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM wcl_cli.cli_account WHERE client_id = 'CL00003010'"
                + " AND status = 'RESTRICTED'", Integer.class)).isGreaterThanOrEqualTo(1);
        assertThatThrownBy(() -> sp.recordKyc(rid(), "CL00003010", "AD", "X", "CMPAML01", null))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("T OR F");
        assertThatThrownBy(() -> sp.recordKyc(rid(), "CL00003010", "ED", null, null, null))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("APPROVER");
        assertThat(sp.recordKyc(rid(), "CL00003010", "ED", null, "CMPAML02", null).result().code()).isEqualTo("0000");
        assertThatThrownBy(() -> sp.recordKyc(rid(), "CL99999999", "KR", null, "OPS01", null))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NOT FOUND");
    }

    static BeneficiaryRequest ben(String action, String id, String tier, String name, String rel, String share) {
        return new BeneficiaryRequest(action, id, tier, name, rel, null, share, "CSV01");
    }

    @AfterAll
    static void dropBeneficiaries() {
        if (jdbc != null) {
            jdbc.update("DELETE FROM wcl_cli.cli_beneficiary");
            jdbc.update("DELETE FROM wcl_cli.cli_sp_request_log WHERE sp_name = 'CLISP008'");
        }
    }

    @Test
    void cl07BeneficiaryLifecycle() {
        String acct = "AC00006120";
        String req = rid();
        var a = sp.beneficiary(req, acct, ben("A", null, "P", "SYNTH SPOUSE", "SPOUSE", "60"));
        assertThat(a.beneficiaryId()).isEqualTo(acct + "B01");
        assertThat(a.primaryTotal()).isEqualTo("60.00");
        var b = sp.beneficiary(rid(), acct, ben("A", null, "P", "SYNTH CHILD", "CHILD", "40"));
        assertThat(b.beneficiaryId()).isEqualTo(acct + "B02");
        assertThat(b.primaryTotal()).isEqualTo("100.00");
        assertThat(b.activeCount()).isEqualTo("0002");
        // replay of the first add returns its outputs and adds nothing
        var again = sp.beneficiary(req, acct, ben("A", null, "P", "SYNTH SPOUSE", "SPOUSE", "60"));
        assertThat(again.beneficiaryId()).isEqualTo(acct + "B01");
        assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM wcl_cli.cli_beneficiary", Integer.class)).isEqualTo(2);
        assertThatThrownBy(() -> sp.beneficiary(rid(), acct, ben("A", null, "P", "SYNTH THIRD", "OTHER", "1")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("EXCEEDS 100.00");
        assertThatThrownBy(() -> sp.beneficiary(rid(), acct, ben("A", null, "P", "synth spouse", "SPOUSE", "1")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("ALREADY A BENEFICIARY");
        var k = sp.beneficiary(rid(), acct, ben("A", null, "K", "SYNTH SIBLING", "SIBLING", "100"));
        assertThat(k.contingentTotal()).isEqualTo("100.00");
        var c = sp.beneficiary(rid(), acct, ben("C", acct + "B01", null, null, null, "50.5"));
        assertThat(c.primaryTotal()).isEqualTo("90.50");
        var r = sp.beneficiary(rid(), acct, ben("R", acct + "B02", null, null, null, null));
        assertThat(r.primaryTotal()).isEqualTo("50.50");
        assertThat(r.activeCount()).isEqualTo("0002");
        assertThatThrownBy(() -> sp.beneficiary(rid(), acct, ben("R", acct + "B02", null, null, null, null)))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NOT ACTIVE");
        assertThatThrownBy(() -> sp.beneficiary(rid(), acct, ben("A", null, "P", "X", "COUSIN", "1")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("RELATION");
        assertThatThrownBy(() -> sp.beneficiary(rid(), acct, ben("A", null, "P", "X", "OTHER", "10.123")))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("SHARE");
    }

    static CreateClientRequest nc(String type, String last, String first, String dob, String tin, String addr,
            String force, String approver) {
        return new CreateClientRequest(type, last, first, dob, tin, "SSN", "US", "US", addr, "EMPL", "D", "N", "3",
                "GROWTH", "50000", "CERT", null, force, approver, "ONB01");
    }

    @AfterAll
    static void dropCreatedClients() {
        if (jdbc != null) {
            jdbc.update("DELETE FROM wcl_cli.cli_invest_profile WHERE invest_profile_id IN (SELECT account_no FROM"
                    + " wcl_cli.cli_sp_request_log WHERE sp_name = 'CLISP001' AND result_code = '0000')");
            jdbc.update("DELETE FROM wcl_cli.cli_client WHERE client_id IN (SELECT account_no FROM"
                    + " wcl_cli.cli_sp_request_log WHERE sp_name = 'CLISP001' AND result_code = '0000')");
            jdbc.update("DELETE FROM wcl_cli.cli_sp_request_log WHERE sp_name = 'CLISP001'");
        }
    }

    @Test
    void createClientDuplicateForceNewAndReplay() {
        String tin = "HT" + UUID.randomUUID().toString().replace("-", "").substring(0, 14).toUpperCase();
        String req = rid();
        var a = sp.createClient(req, nc("IND", "TESTER", "SAM", "19900115", tin, "12 SYNTH STREET", null, null));
        assertThat(a.clientId()).startsWith("CL5");
        assertThat(a.status()).isEqualTo("ACTIVE");
        assertThat(a.cipStatus()).isEqualTo("PEND");
        assertThat(jdbc.queryForObject("SELECT name FROM wcl_cli.cli_client WHERE client_id = ?", String.class,
                a.clientId())).isEqualTo("SAM TESTER");
        assertThat(jdbc.queryForObject("SELECT risk_tolerance FROM wcl_cli.cli_invest_profile WHERE"
                + " invest_profile_id = ?", Integer.class, a.clientId())).isEqualTo(3);
        // WC-SP-004: replay returns the same client
        assertThat(sp.createClient(req, nc("IND", "TESTER", "SAM", "19900115", tin, "12 SYNTH STREET", null, null))
                .clientId()).isEqualTo(a.clientId());
        // CLI-BR-007 duplicate
        try {
            sp.createClient(rid(), nc("IND", "TESTER", "SAM", "19900115", tin, "12 SYNTH STREET", null, null));
            throw new AssertionError("duplicate accepted");
        } catch (WcException.BusinessRule e) {
            assertThat(e.result().code()).isEqualTo("1007");
            assertThat(e.result().message()).contains("EXISTING " + a.clientId());
        }
        // FORCE-NEW without approver is still a duplicate; with Compliance approval it creates
        assertThatThrownBy(() -> sp.createClient(rid(),
                nc("IND", "TESTER", "SAM", "19900115", tin, "12 SYNTH STREET", "Y", null)))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("CLI-BR-007");
        var f = sp.createClient(rid(), nc("IND", "TESTER", "SAM", "19900115", tin, "12 SYNTH STREET", "Y", "CMP01"));
        assertThat(f.clientId()).isNotEqualTo(a.clientId());
        assertThat(f.result().message()).contains("FORCE-NEW");
    }

    @Test
    void createClientValidation() {
        String tin = "HT" + UUID.randomUUID().toString().replace("-", "").substring(0, 14).toUpperCase();
        assertThatThrownBy(() -> sp.createClient(rid(),
                nc("IND", "YOUNG", "KID", "20150115", tin, "12 SYNTH STREET", null, null)))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("CLI-BR-003");
        assertThatThrownBy(() -> sp.createClient(rid(),
                nc("IND", "POBOX", "PAT", "19800115", tin, "P.O. BOX 12", null, null)))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NO PO BOX");
        assertThatThrownBy(() -> sp.createClient(rid(),
                nc("IND", "NOADDR", "PAT", "19800115", tin, "", null, null)))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("CLI-BR-002");
        var e = sp.createClient(rid(), new CreateClientRequest("ENT", "SYNTH HOLDINGS LLC", null, null, tin + "E",
                "EIN", "US", "US", null, null, null, null, null, null, null, null, null, null, null, "ONB01"));
        assertThat(e.clientId()).startsWith("CL5");
        assertThat(jdbc.queryForObject("SELECT dob IS NULL FROM wcl_cli.cli_client WHERE client_id = ?",
                Boolean.class, e.clientId())).isTrue();
    }
}
