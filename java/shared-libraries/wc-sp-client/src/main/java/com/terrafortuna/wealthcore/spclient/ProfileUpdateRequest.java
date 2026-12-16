/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

/**
 * CLISP003 update profile (CL06). A null or blank field keeps its current value. Objective INCOME / PRESERV(ATION)
 * / BALANCED / GROWTH / SPECUL(ATIVE); risk tolerance 1-5; time horizon 1-50 years; liquidity LOW / MED / HIGH;
 * liquid net worth a number &gt;= 0; AML risk LOW / MED / HIGH; PEP Y / N; W-9 CERT / UNC / MISS / EXMP.
 */
public record ProfileUpdateRequest(String objective, String riskTolerance, String timeHorizon, String liquidityNeed,
        String liquidNetWorth, String riskRating, String pepFlag, String w9Status, String user) {
}
