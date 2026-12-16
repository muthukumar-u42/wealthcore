/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/**
 * CLISP005 record KYC result: CIP status after the call, next review date (KR, yyyy-MM-dd), the KYC event id, the
 * restrictions lifted and the accounts opened / restricted.
 */
public record KycResult(String clientId, String cipStatus, String nextReview, String eventId, String lifted,
        String accountsChanged, SpResultCode result) {
    public int liftedCount() {
        return lifted.isBlank() ? 0 : Integer.parseInt(lifted);
    }

    public int accountsChangedCount() {
        return accountsChanged.isBlank() ? 0 : Integer.parseInt(accountsChanged);
    }
}
