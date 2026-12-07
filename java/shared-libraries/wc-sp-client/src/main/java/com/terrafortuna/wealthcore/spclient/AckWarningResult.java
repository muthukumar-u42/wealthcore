/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/**
 * ORDSP007 acknowledge-warning result: warnings still open on the order and its suitability result
 * (WH while any is open, WA once the last one is acknowledged and the order may be routed).
 */
public record AckWarningResult(String orderId, int remaining, String suitResult, SpResultCode result) {
    public boolean released() {
        return result.ok() && remaining == 0 && "WA".equals(suitResult);
    }
}
