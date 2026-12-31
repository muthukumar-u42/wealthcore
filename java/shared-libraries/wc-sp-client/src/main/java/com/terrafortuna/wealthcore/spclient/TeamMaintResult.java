/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** ADVSP003 output. resultId is the rep code, team id, or team id + advisor id. */
public record TeamMaintResult(String resultId, String status, SpResultCode result) {
}
