/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

/**
 * CLISP001 create client. Dates are yyyyMMdd; {@code trustedContact} Y given / D declined; {@code forceNew} Y with
 * {@code approvedBy} lets Compliance create a client that duplicates an existing TIN hash + DOB (CLI-BR-007).
 */
public record CreateClientRequest(String clientType, String lastName, String firstName, String dob, String taxIdHash,
        String tinType, String citizenship, String residence, String addrLine1, String employment,
        String trustedContact, String pepFlag, String riskTolerance, String objective, String liquidNetWorth,
        String w9Status, String w8SignDate, String forceNew, String approvedBy, String user) {
}
