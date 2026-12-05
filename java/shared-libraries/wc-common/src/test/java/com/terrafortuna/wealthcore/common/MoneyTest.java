/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.common;

import static org.assertj.core.api.Assertions.assertThat;

import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

/** Golden values from documentation/srs/tools/golden-values.json (GT-003, GS-08). */
class MoneyTest {
    @Test
    void secFeeRoundsUpGt003() {
        assertThat(Money.secFee(new BigDecimal("94720.00"), new BigDecimal("27.80"))).isEqualByComparingTo("2.64");
    }

    @Test
    void tafRoundsUpAndCaps() {
        BigDecimal rate = new BigDecimal("0.000166");
        BigDecimal cap = new BigDecimal("8.30");
        assertThat(Money.taf(new BigDecimal("800"), rate, cap)).isEqualByComparingTo("0.14");
        assertThat(Money.taf(new BigDecimal("60000"), rate, cap)).isEqualByComparingTo("8.30");
    }

    @Test
    void amountIsHalfUp() {
        assertThat(Money.amount(new BigDecimal("1341.6667"))).isEqualByComparingTo("1341.67");
        assertThat(Money.amount(new BigDecimal("0.125"))).isEqualByComparingTo("0.13");
    }

    @Test
    void resultCodeContract() {
        var r = new SpResultCode("1010", "ORD-BR-010 ACCOUNT AC99999999 NOT FOUND");
        assertThat(r.businessReject()).isTrue();
        assertThat(r.ruleId()).isEqualTo("ORD-BR-010");
        assertThat(new SpResultCode("8002", "WC-SP-002 SQL ERROR").technical()).isTrue();
    }

    @Test
    void businessDateIds() {
        assertThat(BusinessDate.ofYmd("20260316").yymmdd()).isEqualTo("260316");
    }
}
