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
 * Contract test (JV-SP-03): PostgreSQL 16 CALL wcl_ref.refsp010/011/014/015 -> wc-spbridge -> GnuCOBOL. Runs only when
 * WC_PG_URL is set (database/postgres/setup.sh done, REFSP011/015 + REFU0150 compiled with runtime/wcbuild.py).
 * The golden CUSIPs come from documentation/srs/tools/golden-values.json.
 */
class RefSpContractIT {
    static RefSpClient sp;
    static JdbcTemplate jdbc;

    @BeforeAll
    static void connect() {
        String url = System.getenv("WC_PG_URL");
        assumeTrue(url != null && !url.isBlank(), "WC_PG_URL not set - contract test skipped");
        var ds = new DriverManagerDataSource(url, System.getenv().getOrDefault("WC_PG_USER", "wcl"),
                System.getenv().getOrDefault("WC_PG_PASSWORD", "wcl"));
        jdbc = new JdbcTemplate(ds);
        sp = new RefSpClient(jdbc, "wcl_ref");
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

    @Test
    void parameterByEffectiveDate() {
        var taf = sp.parameter(rid(), "TAF_PER_SHARE", "20260316");
        assertThat(taf.value()).isEqualByComparingTo("0.000166");
        var old = sp.parameter(rid(), "sec31_rate", "20240101");
        assertThat(old.value()).isEqualByComparingTo("8.00");
        assertThat(old.effTo()).isEqualTo("20240521");
        var now = sp.parameter(rid(), "SEC31_RATE", "20260316");
        assertThat(now.value()).isEqualByComparingTo("27.80");
        assertThat(now.effFrom()).isEqualTo("20250101");
        assertThatThrownBy(() -> sp.parameter(rid(), "SEC31_RATE", "20240601"))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NO VALUE EFFECTIVE");
        assertThatThrownBy(() -> sp.parameter(rid(), "NOPE", "20260316"))
                .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NOT FOUND");
    }

    @Test
    void overlappingRangesAreRefused() {
        jdbc.update("DELETE FROM wcl_ref.ref_reg_param WHERE param_id = 'ZZ_OVERLAP_IT'");
        jdbc.update("INSERT INTO wcl_ref.ref_reg_param (param_id, eff_from, eff_to, value, approved_by) VALUES "
                + "('ZZ_OVERLAP_IT', '2026-01-01', '2026-12-31', 1, 'IT'), "
                + "('ZZ_OVERLAP_IT', '2026-06-01', '9999-12-31', 2, 'IT')");
        try {
            assertThat(sp.parameter(rid(), "ZZ_OVERLAP_IT", "20260301").value()).isEqualByComparingTo("1");
            assertThatThrownBy(() -> sp.parameter(rid(), "ZZ_OVERLAP_IT", "20260701"))
                    .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("OVERLAPPING");
        } finally {
            jdbc.update("DELETE FROM wcl_ref.ref_reg_param WHERE param_id = 'ZZ_OVERLAP_IT'");
        }
    }

    private static void priceFixture() {
        jdbc.update("DELETE FROM wcl_ref.ref_price WHERE run_id = 'ZZSP012IT'");
        jdbc.update("INSERT INTO wcl_ref.ref_price (security_id, price_date, source, source_rank, price, price_type, "
                + "status, prev_price, change_pct, stale_flag, unchanged_days, usable, run_id) VALUES "
                + "('BLPK', '2025-06-02', 'PRIM', 1, 100.5, 'CLOSE', 'VALID', 100, 0.5, NULL, 0, 'Y', 'ZZSP012IT'), "
                + "('BLPK', '2025-06-03', 'CONS', 2, 101.25, 'LAST', 'VALID', 100.5, 0.74, NULL, 6, 'Y', 'ZZSP012IT'), "
                + "('BLPK', '2025-06-05', 'PRIM', 1, 130, 'CLOSE', 'PENDING-REVIEW', 101.25, 28.4, NULL, 0, 'N', "
                + "'ZZSP012IT')");
    }

    @Test
    void priceAsOfHierarchyAndStaleness() {
        priceFixture();
        try {
            var exact = sp.priceAsOf(rid(), "blpk", "20250602");
            assertThat(exact.price()).isEqualByComparingTo("100.5");
            assertThat(exact.basis()).isEqualTo("AS-OF");
            assertThat(exact.sourceRank()).isEqualTo(1);
            assertThat(exact.staleFlag()).isEmpty();
            var carried = sp.priceAsOf(rid(), "BLPK", "20250604");
            assertThat(carried.priceDate()).isEqualTo("20250603");
            assertThat(carried.basis()).isEqualTo("CARRIED-FWD");
            assertThat(carried.staleFlag()).isEqualTo("ST");
            assertThat(carried.daysOld()).isEqualTo(1);
            var pending = sp.priceAsOf(rid(), "BLPK", "20250605");
            assertThat(pending.price()).isEqualByComparingTo("101.25");
            assertThat(pending.basis()).isEqualTo("PRIOR-USABLE");
            assertThat(pending.pendingReview()).isTrue();
            // 06-03 -> 06-20 is 12 NYSE business days (06-19 Juneteenth); 6 unchanged + 12 >= 10 -> fair value review
            var fv = sp.priceAsOf(rid(), "BLPK", "20250620");
            assertThat(fv.daysOld()).isEqualTo(12);
            assertThat(fv.staleFlag()).isEqualTo("FV");
        } finally {
            jdbc.update("DELETE FROM wcl_ref.ref_price WHERE run_id = 'ZZSP012IT'");
        }
    }

    @Test
    void priceAsOfErrors() {
        priceFixture();
        try {
            assertThatThrownBy(() -> sp.priceAsOf(rid(), "BLPK", "20250530"))
                    .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NO PRICE FOR BLPK");
            assertThatThrownBy(() -> sp.priceAsOf(rid(), "NOPE", "20250602"))
                    .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("NOT FOUND");
            assertThatThrownBy(() -> sp.priceAsOf(rid(), "BLPK", "2025X"))
                    .isInstanceOf(WcException.BusinessRule.class).hasMessageContaining("YYYYMMDD");
        } finally {
            jdbc.update("DELETE FROM wcl_ref.ref_price WHERE run_id = 'ZZSP012IT'");
        }
    }
}
