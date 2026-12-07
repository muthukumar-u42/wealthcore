/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/**
 * TRDSP003 (maker) / TRDSP004 (checker) outcome for a trade cancel request. {@code status} PE pending checker,
 * AP approved (queued for TRDB6100 in JTRDCXLP), RJ rejected, EX extracted to the CXLREQ landing file.
 */
public record CancelRequestResult(String cancelReqId, String tradeId, String status, SpResultCode result) {
    public boolean pending() {
        return "PE".equals(status);
    }

    public boolean approved() {
        return "AP".equals(status);
    }
}
