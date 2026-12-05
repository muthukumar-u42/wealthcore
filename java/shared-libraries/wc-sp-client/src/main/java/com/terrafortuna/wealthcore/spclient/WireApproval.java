/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** CSHSP005 checker decision: status AWAIT2 (first of two checkers) or APPROVED. */
public record WireApproval(String wireId, String status, SpResultCode result) {
    public boolean released() {
        return "APPROVED".equals(status);
    }
}
