/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** CLISP008 result: the beneficiary id and the account's active count and tier totals after the change. */
public record BeneficiaryResult(String accountNo, String beneficiaryId, String activeCount, String primaryTotal,
        String contingentTotal, SpResultCode result) {
}
