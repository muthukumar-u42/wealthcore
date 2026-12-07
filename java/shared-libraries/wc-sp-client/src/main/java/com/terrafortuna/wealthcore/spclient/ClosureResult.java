/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** CLISP007 account closure step (CL08, CLI-BR-031): the account status after the call. */
public record ClosureResult(String accountNo, String status, SpResultCode result) {
}
