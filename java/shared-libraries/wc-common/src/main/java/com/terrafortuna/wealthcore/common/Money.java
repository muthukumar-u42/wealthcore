/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.common;

import java.math.BigDecimal;
import java.math.RoundingMode;

/**
 * Money rules shared with the COBOL estate (JV-004): scale 2, HALF_UP for amounts,
 * CEILING for regulatory fees (SEC Section 31, FINRA TAF - TRD-BR-031/032).
 */
public final class Money {
    public static final int SCALE = 2;

    private Money() {
    }

    /** Amount rounding used by COMPUTE ... ROUNDED (half up, 2 dp). */
    public static BigDecimal amount(BigDecimal v) {
        return v.setScale(SCALE, RoundingMode.HALF_UP);
    }

    /** Regulatory fee rounding: always up to the next cent. */
    public static BigDecimal regulatoryFee(BigDecimal v) {
        return v.setScale(SCALE, RoundingMode.CEILING);
    }

    /** Parse a money string exactly (never via double). */
    public static BigDecimal of(String s) {
        return amount(new BigDecimal(s.trim()));
    }

    /** SEC Section 31 fee: principal x rate per million, rounded up (GT-003: 94,720 x 27.80 -> 2.64). */
    public static BigDecimal secFee(BigDecimal principal, BigDecimal ratePerMillion) {
        return regulatoryFee(principal.multiply(ratePerMillion).divide(BigDecimal.valueOf(1_000_000)));
    }

    /** FINRA TAF: shares x per-share rate, rounded up, capped (GT-003: 800 sh -> 0.14; GS-08 cap 8.30). */
    public static BigDecimal taf(BigDecimal shares, BigDecimal perShare, BigDecimal cap) {
        BigDecimal fee = regulatoryFee(shares.multiply(perShare));
        return fee.min(cap);
    }
}
