/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** CLISP004 result: the SSI id (12 chars), the SSI it replaced (blank when none), the account and client. */
public record SsiResult(String ssiId, String replacedSsiId, String accountNo, String clientId, SpResultCode result) {
}
