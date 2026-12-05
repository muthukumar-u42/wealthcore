/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;

/**
 * CSHSP002 available-to-withdraw decision (CSH-BR-030). {@link #allowed()} is true for 0000; 1422 (amount above
 * available) and 1423 (account restricted) are decisions the caller shows, not errors.
 */
public record WithdrawalCheck(String accountNo, BigDecimal requested, BigDecimal available, boolean blocked,
        String blockReason, SpResultCode result) {
    public boolean allowed() {
        return result.ok();
    }
}
