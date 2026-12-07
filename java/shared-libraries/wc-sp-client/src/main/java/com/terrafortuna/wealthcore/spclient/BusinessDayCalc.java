/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/**
 * REFSP010 business-day answer (REF-BR-010/011/012). {@code date} is the result date (ADD), DATE-IN-2 (CNT) or the
 * date asked about (INFO); {@code count} is the days added (ADD), the business days after DATE-IN up to DATE-IN-2
 * inclusive (CNT) or the running business-day sequence (INFO). {@code holiday} names the holiday of a non-business
 * DATE-IN (ADD / INFO) or DATE-IN-2 (CNT).
 */
public record BusinessDayCalc(String date, int count, boolean businessDay, boolean monthEnd, boolean earlyClose,
        String holiday, SpResultCode result) {
}
