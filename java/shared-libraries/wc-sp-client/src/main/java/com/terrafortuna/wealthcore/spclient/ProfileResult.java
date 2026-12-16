/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/**
 * CLISP003 result: the client profile after the save, the refresh date (CLI-BR-024), the number of the client's
 * accounts the profile was applied to and the number of changed attributes (0 = refresh only).
 */
public record ProfileResult(String clientId, String objective, String riskTolerance, String timeHorizon,
        String liquidityNeed, String liquidNetWorth, String profileDate, String accounts, String changes,
        SpResultCode result) {
    public int accountCount() {
        return accounts.isBlank() ? 0 : Integer.parseInt(accounts);
    }

    public int changeCount() {
        return changes.isBlank() ? 0 : Integer.parseInt(changes);
    }
}
