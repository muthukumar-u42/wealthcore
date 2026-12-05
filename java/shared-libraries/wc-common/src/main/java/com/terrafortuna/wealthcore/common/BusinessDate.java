/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.common;

import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Objects;

/**
 * Business date as published by REF (REFSP010 / WCL.REF.BUSDT). JV-004: services never
 * use the system clock for business logic; they obtain a BusinessDate from a provider.
 */
public record BusinessDate(LocalDate date) {
    private static final DateTimeFormatter YMD = DateTimeFormatter.BASIC_ISO_DATE;

    public BusinessDate {
        Objects.requireNonNull(date, "date");
    }

    /** From the mainframe PIC 9(8) form, e.g. 20260316. */
    public static BusinessDate ofYmd(String yyyymmdd) {
        return new BusinessDate(LocalDate.parse(yyyymmdd.trim(), YMD));
    }

    public String ymd() {
        return date.format(YMD);
    }

    /** YYMMDD used in WealthCore ids (journal J260316TRD00041, order O260316...). */
    public String yymmdd() {
        return ymd().substring(2);
    }

    /** Source of the current business date (REF-owned). */
    @FunctionalInterface
    public interface Provider {
        BusinessDate current();
    }
}
