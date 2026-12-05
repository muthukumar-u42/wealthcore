/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;

/** CSHSP001 balance inquiry result: buckets as of busDate and the CSH-BR-001 available cash. */
public record CashBalance(String accountNo, String busDate, BigDecimal cash, BigDecimal sweep, BigDecimal marginDebit,
        BigDecimal shortBalance, BigDecimal pendingCredit, BigDecimal pendingDebit, BigDecimal available,
        SpResultCode result) {
}
