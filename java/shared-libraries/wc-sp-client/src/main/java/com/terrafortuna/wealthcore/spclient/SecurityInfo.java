/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** REFSP011 security lookup result; tradable only when the status is ACTIVE (REF-BR-004 / ORD-BR-012). */
public record SecurityInfo(String securityId, String cusip, String isin, String symbol, String description,
        String assetClass, String status, int riskClass, boolean marginable, boolean tradable, SpResultCode result) {
}
