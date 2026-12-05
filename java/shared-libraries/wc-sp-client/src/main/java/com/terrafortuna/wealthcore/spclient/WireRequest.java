/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/**
 * CSHSP003 wire request (maker side of CSH-BR-031). The wire is created PENDING; {@link #callbackRequired()} is
 * true for amounts above 50,000 or a beneficiary added less than 10 days ago, {@link #checkersRequired()} is 2
 * above 1,000,000.
 */
public record WireRequest(String wireId, String status, boolean callbackRequired, int checkersRequired,
        SpResultCode result) {
}
