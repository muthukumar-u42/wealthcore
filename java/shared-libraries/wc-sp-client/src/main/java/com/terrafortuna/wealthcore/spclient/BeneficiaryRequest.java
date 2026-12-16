/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

/**
 * CLISP008 beneficiary maintenance (CL07). {@code action} A add (tier P primary / K contingent, name, relation,
 * optional dob yyyyMMdd, share), C change share (beneficiaryId, share), R remove (beneficiaryId).
 */
public record BeneficiaryRequest(String action, String beneficiaryId, String tier, String name, String relation,
        String dob, String share, String user) {
}
