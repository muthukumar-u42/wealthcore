/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;

/**
 * TRDSP001 trade inquiry (TR01 / TR04): the booked trade as mirrored from TRDMAST after the EOD close. Dates are
 * yyyyMMdd (settle date blank until known); {@code reversalInd} C marks a cancel record whose
 * {@code origTradeId} is the cancelled trade. Net amount follows TRD-BR-037.
 */
public record TradeInfo(String tradeId, String orderId, String accountNo, String side, String securityId,
        String symbol, String tradeDate, String settleDate, BigDecimal filledQty, BigDecimal avgPrice,
        BigDecimal principal, BigDecimal accruedInterest, BigDecimal commission, BigDecimal secFee, BigDecimal tafFee,
        BigDecimal otherFee, BigDecimal netAmount, String status, String stage, String confirmNo, String reversalInd,
        String origTradeId, String advisorId, SpResultCode result) {

    /** Commission + SEC + TAF + other fees (the charge rows of TRD_CHARGE). */
    public BigDecimal totalCharges() {
        return commission.add(secFee).add(tafFee).add(otherFee);
    }

    public boolean cancelRecord() {
        return "C".equals(reversalInd);
    }
}
