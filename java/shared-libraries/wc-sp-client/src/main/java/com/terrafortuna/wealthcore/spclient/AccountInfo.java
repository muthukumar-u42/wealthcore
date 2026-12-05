/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.util.List;

/**
 * CLISP006 account inquiry: status, verification digit (CLI-BR-001, printed as {@code AC00004417-2}), client AML
 * rating / CIP status, active restriction codes and the functions they block (CLI-BR-030/031).
 */
public record AccountInfo(String accountNo, String clientId, String acctType, String status, String checkDigit,
        String amlRating, String cipStatus, List<String> restrictions, boolean buyBlocked, boolean sellBlocked,
        SpResultCode result) {

    /** Account number with the verification digit as printed on statements and confirms. */
    public String display() {
        return accountNo + "-" + checkDigit;
    }
}
