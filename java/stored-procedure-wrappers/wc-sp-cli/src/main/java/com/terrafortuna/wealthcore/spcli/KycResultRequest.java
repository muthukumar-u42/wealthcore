/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcli;

/** CLISP005 body: result type CV / AD / ED / KR, decision T / F (AD), approver, optional note. */
public record KycResultRequest(String resultType, String decision, String approver, String note) {
}
