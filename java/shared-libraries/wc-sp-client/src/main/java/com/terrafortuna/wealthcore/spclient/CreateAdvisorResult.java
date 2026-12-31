/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** ADVSP001 result: the advisor id (or the existing one on a 1007 duplicate) and status ACTIVE or PENDING. */
public record CreateAdvisorResult(String advisorId, String status, SpResultCode result) {
}
