/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * CSHSP006 cash activity page, newest value date first (the API form of CS04). {@code total}, {@code credits},
 * {@code debits} (positive) and {@code net} cover the whole filter, not only the page. {@code nextKey} is
 * YYYYMMDD + movement id of the last row; pass it as the after key while {@code more} is true.
 */
public record CashActivityPage(int total, BigDecimal credits, BigDecimal debits, BigDecimal net, List<Row> rows,
        boolean more, String nextKey, SpResultCode result) {
    /** One movement ({@code valueDate} yyyyMMdd). */
    public record Row(String moveId, String valueDate, String type, BigDecimal amount, String sourceApp,
            String sourceRef, String status) {
    }

    static final int ROW_LEN = 100;

    /** Parses the fixed 100-byte rows of p_rows (layout in CSHSP006). */
    static List<Row> parse(String raw, int count) {
        List<Row> out = new ArrayList<>();
        String s = raw == null ? "" : raw;
        for (int i = 0; i < count; i++) {
            int b = i * ROW_LEN;
            if (s.length() < b + ROW_LEN) {
                s = String.format("%-" + (b + ROW_LEN) + "s", s);
            }
            String r = s.substring(b, b + ROW_LEN);
            out.add(new Row(r.substring(0, 20).strip(), r.substring(20, 28).strip(), r.substring(28, 36).strip(),
                    new BigDecimal(r.substring(36, 52).strip()), r.substring(52, 60).strip(),
                    r.substring(60, 90).strip(), r.substring(90, 94).strip()));
        }
        return out;
    }
}
