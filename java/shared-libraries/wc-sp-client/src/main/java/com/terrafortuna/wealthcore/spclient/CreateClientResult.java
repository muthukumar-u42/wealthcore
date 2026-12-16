/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** CLISP001 result: the new client id (or the existing one on a 1007 duplicate), status and CIP status (PEND). */
public record CreateClientResult(String clientId, String status, String cipStatus, SpResultCode result) {
}
