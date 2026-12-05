/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/**
 * REFSP015 CUSIP validation (REF-BR-001) with the US ISIN built from it (REF-BR-002). For an 8-character base
 * {@code valid} is false and {@code checkDigit}/{@code cusip} carry the computed digit (result 1002).
 */
public record CusipCheck(String input, String checkDigit, boolean valid, String cusip, String isin,
        SpResultCode result) {
}
