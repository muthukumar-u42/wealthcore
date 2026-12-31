/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

/** ADVSP001 input. advisorId blank assigns the next ADV + 5 digits. hireDate is YYYYMMDD or blank for today. */
public record CreateAdvisorRequest(String advisorId, String name, String crdNo, String hireDate,
        String branch, String registrations, String states, String user) {
}
