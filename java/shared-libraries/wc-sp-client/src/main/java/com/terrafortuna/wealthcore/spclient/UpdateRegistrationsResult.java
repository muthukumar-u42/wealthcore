/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** ADVSP002 result: status after the replacement, and the stored registrations and states. */
public record UpdateRegistrationsResult(String status, String registrations, String states, SpResultCode result) {
}
