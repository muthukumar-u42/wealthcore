/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.util.Arrays;
import java.util.List;

/** CLISP009 restriction add / remove (CL04): the row id and the account's active codes after the change. */
public record RestrictionResult(String accountNo, String restrictionId, String activeCodes, SpResultCode result) {
    public List<String> active() {
        return activeCodes.isBlank() ? List.of() : Arrays.asList(activeCodes.strip().split("\\s+"));
    }
}
