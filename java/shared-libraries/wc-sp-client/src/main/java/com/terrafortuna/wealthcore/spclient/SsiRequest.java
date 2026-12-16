/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

/**
 * CLISP004 add SSI (CL05). {@code scope} A account-specific (accountNo) or C client default (clientId); asset class
 * EQ / FI / OPT / MF / ALL; method DTC / DVP / FED / WIRE; DTC participant 4 digits (DTC / DVP); agent id ABA
 * (9 digits) or BIC (8 / 11); maker and checker must differ; callback "Y" (STL-BR-012).
 */
public record SsiRequest(String scope, String accountNo, String clientId, String assetClass, String method,
        String dtcParticipant, String agentId, String agentAccount, String beneficiary, String maker, String checker,
        String callback) {
}
