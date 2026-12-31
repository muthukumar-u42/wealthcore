/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** ADVSP006 output. Amounts are the stored payout statement figures for one advisor and period. */
public record PayoutStatementResult(String grossProd, String adjustedProd, String payout, String deferred,
        String clawbacks, String net, SpResultCode result) {
}
