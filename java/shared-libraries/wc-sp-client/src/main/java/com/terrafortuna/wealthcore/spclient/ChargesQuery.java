/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import java.math.BigDecimal;

/**
 * TRDSP006 input: side B/S, quantity (face amount for bonds), price (percent of par for bonds), accrued interest,
 * trade date yyyyMMdd, schedule override (null = by asset class), e-delivery and household AUM (TRD-BR-036).
 */
public record ChargesQuery(String accountNo, String securityId, String side, BigDecimal quantity, BigDecimal price,
        BigDecimal accruedInterest, String tradeDate, String scheduleId, boolean eDelivery,
        BigDecimal householdAum) {
}
