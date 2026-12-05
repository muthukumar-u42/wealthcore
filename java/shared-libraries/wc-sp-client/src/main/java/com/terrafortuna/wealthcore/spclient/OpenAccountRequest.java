/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

/**
 * CLISP002 OPEN-ACCOUNT input (CLI volume section 8). {@code marginAgreementDate} is yyyyMMdd or blank,
 * {@code profileJson} the profile answers kept on CLI_SP_REQUEST_LOG (max 500 characters locally).
 */
public record OpenAccountRequest(String clientId, String acctType, String advisorId, String feeScheduleId,
        String lotMethod, String marginAgreementDate, String profileJson) {
}
