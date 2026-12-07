/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;

/**
 * REFSP013 accrued interest for a face amount settling on a date (REF-BR-030..035): the amount rounded once to the
 * cent, accrued and period days, the accrual start (last coupon or dated date), next coupon, convention (3036 / AAIC /
 * A360 / A365) and the odd first period (blank, SHORT or LONG; REF-BR-034).
 */
public record AccruedInterest(String securityId, String settleDate, BigDecimal face, BigDecimal accrued, int days,
        int periodDays, String accrualStart, String nextCoupon, String convention, String oddPeriod,
        SpResultCode result) {
}
