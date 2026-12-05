/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** CLISP002 result: CLI-assigned account number, verification digit and status (OPEN or PENDING CIP). */
public record OpenAccountResult(String accountNo, String checkDigit, String status, SpResultCode result) {
}
