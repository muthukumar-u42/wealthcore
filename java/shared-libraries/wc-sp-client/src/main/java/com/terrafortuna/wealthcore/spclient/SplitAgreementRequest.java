/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

/**
 * ADVSP004 input. legs is ADV10001:P:60.0000;ADV10002:S:40.0000.
 * approved lists the leg advisors that approved, separated by spaces.
 */
public record SplitAgreementRequest(String agreementId, String repCode, String effFrom, String effTo,
        String businessDate, String legs, String approved, String branchMgr, String compliance,
        String finance, String user) {
}
