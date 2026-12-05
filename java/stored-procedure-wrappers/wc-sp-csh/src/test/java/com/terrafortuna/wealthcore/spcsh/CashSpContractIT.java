/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcsh;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.CashSpClient;
import java.math.BigDecimal;
import java.util.UUID;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * Contract test (JV-SP-03): PostgreSQL 16 CALL wcl_csh.cshsp001/002 -> wc-spbridge -> GnuCOBOL. Runs only when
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
}
