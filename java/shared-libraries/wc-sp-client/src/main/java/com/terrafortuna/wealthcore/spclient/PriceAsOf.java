/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;

/**
 * REFSP012 price of a security as of a date (REF-BR-020/021/023). {@code basis} is AS-OF, CARRIED-FWD (no price on
 * the date, latest earlier one, stale) or PRIOR-USABLE (a newer price is pending review, so the prior one stands);
 * {@code staleFlag} is blank, ST (stale) or FV (fair value review); {@code daysOld} counts NYSE business days.
 */
public record PriceAsOf(String securityId, String asOf, BigDecimal price, String priceDate, String source,
        int sourceRank, String status, String basis, String staleFlag, int daysOld, boolean pendingReview,
        SpResultCode result) {
}
