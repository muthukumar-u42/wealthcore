/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcli;

/** CL04 add body: code (CLI-BR-030), reason, optional end date yyyyMMdd, approving user. */
public record RestrictionRequest(String code, String reason, String effTo, String user) {
}
