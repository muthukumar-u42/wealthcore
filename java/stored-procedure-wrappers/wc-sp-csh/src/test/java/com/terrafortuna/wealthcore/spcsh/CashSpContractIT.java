/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcsh;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.CashSpClient;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.UUID;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * Contract test (JV-SP-03): PostgreSQL 16 CALL wcl_csh.cshsp001/002/003/004/005 -> wc-spbridge -> GnuCOBOL. Runs only when
 * WC_PG_URL is set (database/postgres/setup.sh done, CSHSP001/002 compiled with runtime/wcbuild.py).
 */
class CashSpContractIT {
    static CashSpClient sp;
    static JdbcTemplate jdbc;

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        var ds = new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl"));
        jdbc = new JdbcTemplate(ds);
        sp = new CashSpClient(jdbc, "wcl_csh");
    }

    static String rid() {
        return UUID.randomUUID().toString();
    }

    @Test
    void seededSweepAccountBalances() {
        var b = sp.balances(rid(), "AC00004417", null);
        assertThat(b.result().code()).isEqualTo("0000");
        assertThat(b.sweep()).isEqualByComparingTo("60000.00");
        assertThat(b.available()).isEqualByComparingTo("60000.00");
    }

    @Test
    void marginDebitIsNotAvailable() {
        var b = sp.balances(rid(), "AC00009020", "20260331");
        assertThat(b.marginDebit()).isEqualByComparingTo("50000.00");
        assertThat(b.available()).isEqualByComparingTo("0.00");
    }

    @Test
    void unknownAccountThrows1404() {
        assertThatThrownBy(() -> sp.balances(rid(), "NOPE000000", null))
                .isInstanceOf(WcException.BusinessRule.class);
    }

    @Test
    void withdrawalDecisions() {
        assertThat(sp.availableToWithdraw(rid(), "AC00003388", new BigDecimal("100")).allowed()).isTrue();
        var over = sp.availableToWithdraw(rid(), "AC00004417", new BigDecimal("70000"));
        assertThat(over.result().code()).isEqualTo("1422");
        assertThat(over.available()).isEqualByComparingTo("60000.00");
        assertThatThrownBy(() -> sp.availableToWithdraw(rid(), "AC00004417", new BigDecimal("-1")))
                .isInstanceOf(WcException.BusinessRule.class);
    }

    @Test
    void restrictedAccountIsBlocked() {
        // the bridge runs the module on its own connection, so the status change must be committed
        jdbc.update("UPDATE wcl_cli.cli_account SET status = 'FROZEN' WHERE account_no = 'AC00009001'");
        try {
            var w = sp.availableToWithdraw(rid(), "AC00009001", BigDecimal.ONE);
            assertThat(w.result().code()).isEqualTo("1423");
            assertThat(w.blocked()).isTrue();
        } finally {
            jdbc.update("UPDATE wcl_cli.cli_account SET status = 'OPEN' WHERE account_no = 'AC00009001'");
        }
    }

    static String daysAgo(int n) {
        return LocalDate.now().minusDays(n).format(DateTimeFormatter.BASIC_ISO_DATE);
    }

    static void assertRejected(Runnable call, String code) {
        assertThatThrownBy(call::run).isInstanceOfSatisfying(WcException.BusinessRule.class,
                e -> assertThat(e.result().code()).isEqualTo(code));
    }

    @Test
    void caCashPostingCreditsCashOncePerEvent() {
        jdbc.update("INSERT INTO wcl_cpa.cpa_event (event_id, type, security_id, pay_date, status) VALUES "
                + "('CAIT0001', 'DIV', 'GT-001', DATE '2026-03-25', 'ENTL') ON CONFLICT DO NOTHING");
        jdbc.update("INSERT INTO wcl_cpa.cpa_entitlement (event_id, account_no, gross_cash, withholding, net_cash, "
                + "status) VALUES ('CAIT0001', 'AC00009011', 300, 72, 228, 'CALC'), ('CAIT0001', 'AC00009012', 300, "
                + "0, 300, 'HELD-SHORT') ON CONFLICT DO NOTHING");
        String rq = rid();
        try {
            var p = sp.postCaCash(rq, "AC00009011", "CAIT0001", new BigDecimal("228.00"), null, null);
            assertThat(p.moveId()).startsWith("M260325S");
            assertThat(p.cashAfter()).isEqualByComparingTo("228.00");
            assertThat(p.availableAfter()).isEqualByComparingTo("5228.00");
            var again = sp.postCaCash(rq, "AC00009011", "CAIT0001", new BigDecimal("228.00"), null, null);
            assertThat(again.moveId()).isEqualTo(p.moveId());
            assertRejected(() -> sp.postCaCash(rid(), "AC00009011", "CAIT0001", new BigDecimal("228.00"), null,
                    null), "1409");
            assertRejected(() -> sp.postCaCash(rid(), "AC00009012", "CAIT0001", new BigDecimal("300.00"), null,
                    null), "1451");
            assertThat(jdbc.queryForObject("SELECT COUNT(*) FROM wcl_csh.csh_movement WHERE source_ref = 'CAIT0001'",
                    Integer.class)).isEqualTo(1);
        } finally {
            jdbc.update("DELETE FROM wcl_csh.csh_movement WHERE source_ref = 'CAIT0001'");
            jdbc.update("DELETE FROM wcl_csh.csh_sp_request_log WHERE request_id = ?", rq);
            jdbc.update("DELETE FROM wcl_csh.csh_balance WHERE account_no = 'AC00009011' "
                    + "AND bus_date = DATE '2026-03-25'");
            jdbc.update("DELETE FROM wcl_cpa.cpa_entitlement WHERE event_id = 'CAIT0001'");
            jdbc.update("DELETE FROM wcl_cpa.cpa_event WHERE event_id = 'CAIT0001'");
        }
    }

    @Test
    void gs31SameUserRejectedAndCallbackAbove50k() {
        // CSH-EX-4: 75,000 to a beneficiary added 4 days ago needs maker + different checker + call-back
        String rq = rid();
        var w = sp.requestWire(rq, "AC00006120", new BigDecimal("75000"), "BEN0001", daysAgo(4), false, "", "MAKER01");
        assertThat(w.status()).isEqualTo("PENDING");
        assertThat(w.callbackRequired()).isTrue();
        assertThat(w.checkersRequired()).isEqualTo(1);
        assertThat(sp.requestWire(rq, "AC00006120", new BigDecimal("75000"), "BEN0001", daysAgo(4), false, "",
                "MAKER01").wireId()).isEqualTo(w.wireId());
        assertRejected(() -> sp.approveWire(rid(), w.wireId(), "MAKER01", true), "1030");
        assertRejected(() -> sp.approveWire(rid(), w.wireId(), "CHECK01", false), "1033");
        assertThat(sp.approveWire(rid(), w.wireId(), "CHECK01", true).released()).isTrue();
        assertRejected(() -> sp.approveWire(rid(), w.wireId(), "CHECK02", true), "1409");
    }

    @Test
    void smallWireToEstablishedBeneficiaryNeedsNoCallback() {
        var w = sp.requestWire(rid(), "AC00006120", new BigDecimal("20000"), "BEN0002", daysAgo(400), false, "",
                "MAKER01");
        assertThat(w.callbackRequired()).isFalse();
        assertThat(sp.approveWire(rid(), w.wireId(), "CHECK01", false).released()).isTrue();
    }

    @Test
    void thirdPartyWithoutLoaAndOverAvailableAreRejected() {
        assertRejected(() -> sp.requestWire(rid(), "AC00006120", new BigDecimal("1000"), "BEN0003", daysAgo(400),
                true, "", "MAKER01"), "1032");
        assertRejected(() -> sp.requestWire(rid(), "AC00006120", new BigDecimal("200000"), "BEN0003", daysAgo(400),
                false, "", "MAKER01"), "1422");
    }

    @Test
    void aboveOneMillionNeedsTwoDistinctCheckers() {
        jdbc.update("INSERT INTO wcl_csh.csh_balance (account_no, bus_date, cash_bal, margin_bal, short_bal, "
                + "sweep_bal, pending_credit, pending_debit) VALUES ('AC00006120', DATE '2099-12-31', 2000000, 0, 0, "
                + "0, 0, 0)");
        try {
            var w = sp.requestWire(rid(), "AC00006120", new BigDecimal("1500000"), "BEN0002", daysAgo(400), false,
                    "", "MAKER01");
            assertThat(w.checkersRequired()).isEqualTo(2);
            assertThat(sp.approveWire(rid(), w.wireId(), "CHECK01", true).status()).isEqualTo("AWAIT2");
            assertRejected(() -> sp.approveWire(rid(), w.wireId(), "CHECK01", true), "1030");
            assertThat(sp.approveWire(rid(), w.wireId(), "TOPSMGR1", true).released()).isTrue();
        } finally {
            jdbc.update("DELETE FROM wcl_csh.csh_balance WHERE account_no = 'AC00006120' "
                    + "AND bus_date = DATE '2099-12-31'");
        }
    }
}
