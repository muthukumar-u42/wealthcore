/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;

/**
 * TRDSP006 pre-trade charges (TRD-BR-030..037): principal, commission (schedule {@code scheduleUsed}; waiver WR
 * wrap / HO house / ZR zero schedule), SEC 31 and TAF on sells, handling without e-delivery, and the net amount
 * (buy = principal + AI + commission + handling; sell = principal + AI - commission - SEC - TAF - handling).
 */
public record ChargesWhatIf(BigDecimal principal, BigDecimal commission, BigDecimal secFee, BigDecimal tafFee,
        BigDecimal handling, BigDecimal netAmount, String waiverCode, String scheduleUsed, String assetClass,
        SpResultCode result) {

    public BigDecimal totalCharges() {
        return commission.add(secFee).add(tafFee).add(handling);
    }
}
