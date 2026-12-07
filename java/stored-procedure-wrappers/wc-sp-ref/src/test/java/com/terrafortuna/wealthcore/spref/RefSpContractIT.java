/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spref;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.RefSpClient;
import com.terrafortuna.wealthcore.spclient.RefSpClient.DayFunction;
import com.terrafortuna.wealthcore.spclient.RefSpClient.KeyType;
import java.util.UUID;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.datasource.DriverManagerDataSource;

/**
 * Contract test (JV-SP-03): PostgreSQL 16 CALL wcl_ref.refsp010/011/015 -> wc-spbridge -> GnuCOBOL. Runs only when
 * WC_PG_URL is set (database/postgres/setup.sh done, REFSP011/015 + REFU0150 compiled with runtime/wcbuild.py).
 * The golden CUSIPs come from documentation/srs/tools/golden-values.json.
 */
class RefSpContractIT {
    static RefSpClient sp;

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        var ds = new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl"));
        sp = new RefSpClient(new JdbcTemplate(ds), "wcl_ref");
    }

    static String rid() {
        return UUID.randomUUID().toString();
    }

    @Test
    void goldenCusipsAreValid() {
        for (String c : new String[] {"99Z1TF107", "99Z2BL101", "99Z3NWAA0", "99Z4QR108"}) {
            var r = sp.validateCusip(rid(), c);
            assertThat(r.valid()).as(c).isTrue();
            assertThat(r.isin()).isEqualTo("US" + c + r.isin().substring(11));
        }
    }

    @Test
    void checkDigitForBaseAndMismatch() {
        var base = sp.validateCusip(rid(), "99Z1TF10");
        assertThat(base.checkDigit()).isEqualTo("7");
        assertThat(base.result().code()).isEqualTo("1002");
        var bad = sp.validateCusip(rid(), "99Z9NW107");
        assertThat(bad.valid()).isFalse();
        assertThat(bad.checkDigit()).isEqualTo("9");
        assertThat(bad.result().code()).isEqualTo("1001");
    }

    @Test
    void lookupByCusipAndSymbol() {
        var byCusip = sp.lookup(rid(), KeyType.CUSIP, "99Z3NWAA0");
        assertThat(byCusip.securityId()).isEqualTo("NWND31");
        assertThat(byCusip.assetClass()).isEqualTo("CB");
        var bySym = sp.lookup(rid(), KeyType.SYMBOL, "tfac");
        assertThat(bySym.securityId()).isEqualTo("TFAC");
        assertThat(bySym.tradable()).isTrue();
        assertThat(bySym.riskClass()).isEqualTo(3);
    }

    @Test
    void haltedSecurityIsNotTradable() {
        var h = sp.lookup(rid(), KeyType.SECURITY_ID, "HLTD");
        assertThat(h.status()).isEqualTo("HALTED");
        assertThat(h.tradable()).isFalse();
    }

    @Test
    void unknownSecurityThrows1404() {
        assertThatThrownBy(() -> sp.lookup(rid(), KeyType.SECURITY_ID, "NOPE"))
                .isInstanceOf(WcException.BusinessRule.class);
    }

    @Test
    void settlementAndHolidayRoll() {
        var t2 = sp.businessDays(rid(), DayFunction.ADD, "NYSE", "20260316", "", 2);
        assertThat(t2.date()).isEqualTo("20260318");
        var gf = sp.businessDays(rid(), DayFunction.ADD, "NYSE", "20260402", "", 1);
        assertThat(gf.date()).as("T+1 over Good Friday").isEqualTo("20260406");
        var rolled = sp.businessDays(rid(), DayFunction.ADD, "", "20260403", "", 0);
        assertThat(rolled.date()).isEqualTo("20260406");
        assertThat(rolled.holiday()).isEqualTo("GOOD FRIDAY");
        var back = sp.businessDays(rid(), DayFunction.ADD, "NYSE", "20260404", "", -1);
        assertThat(back.date()).isEqualTo("20260402");
        var sifma = sp.businessDays(rid(), DayFunction.ADD, "SIFMA", "20261009", "", 1);
        assertThat(sifma.date()).as("SIFMA closed on Columbus Day").isEqualTo("20261013");
    }

    @Test
    void countAndInfo() {
        assertThat(sp.businessDays(rid(), DayFunction.COUNT, "NYSE", "20260316", "20260319", 0).count()).isEqualTo(3);
        assertThat(sp.businessDays(rid(), DayFunction.COUNT, "NYSE", "20260227", "20260331", 0).count())
                .isEqualTo(22);
        var me = sp.businessDays(rid(), DayFunction.INFO, "NYSE", "20260331", "", 0);
        assertThat(me.businessDay()).isTrue();
        assertThat(me.monthEnd()).isTrue();
        assertThat(sp.businessDays(rid(), DayFunction.INFO, "NYSE", "20261127", "", 0).earlyClose()).isTrue();
    }

    @Test
    void calendarErrors() {
        assertThatThrownBy(() -> sp.businessDays(rid(), DayFunction.INFO, "NYSE", "20301231", "", 0))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("REF-BR-013");
        assertThatThrownBy(() -> sp.businessDays(rid(), DayFunction.COUNT, "NYSE", "20260319", "20260316", 0))
                .isInstanceOf(WcException.BusinessRule.class);
        assertThatThrownBy(() -> sp.businessDays(rid(), DayFunction.ADD, "LSE", "20260316", "", 1))
                .isInstanceOf(WcException.BusinessRule.class);
    }
}
