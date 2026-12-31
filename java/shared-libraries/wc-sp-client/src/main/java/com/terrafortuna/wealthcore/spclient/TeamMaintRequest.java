/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

/** ADVSP003 input. action R rep code, T team, M member. */
public record TeamMaintRequest(String action, String repCode, String ownerType, String ownerId,
        String branch, String teamId, String teamName, String advisorId, String memberPct, String user) {
}
