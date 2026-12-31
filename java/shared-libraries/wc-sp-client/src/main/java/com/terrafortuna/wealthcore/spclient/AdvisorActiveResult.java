/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** ADVSP005 output. active is Y when the advisor passes ADV-BR-001 for the requested business and state. */
public record AdvisorActiveResult(String status, String registrations, String states, String active,
        SpResultCode result) {
}
