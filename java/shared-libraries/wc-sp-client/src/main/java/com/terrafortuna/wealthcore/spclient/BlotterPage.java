/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * ORDSP006 blotter page, newest order first. {@code nextKey} is the last order id of the page; pass it as the after
 * key for the next page while {@code more} is true (keyset paging, stable while new orders arrive).
 */
public record BlotterPage(List<Row> rows, boolean more, String nextKey, SpResultCode result) {
    /** One blotter line ({@code created} yyyyMMddHHmm). */
    public record Row(String orderId, String accountNo, String side, String securityId, BigDecimal quantity,
            String orderType, BigDecimal limitPrice, String tif, String status, String enteredBy, String created) {
    }

    static final int ROW_LEN = 100;

    /** Parses the fixed 100-byte rows of p_rows (layout in ORDSP006). */
    static List<Row> parse(String raw, int count) {
        List<Row> out = new ArrayList<>();
        String s = raw == null ? "" : raw;
        for (int i = 0; i < count; i++) {
            int b = i * ROW_LEN;
            if (s.length() < b + ROW_LEN) {
                s = String.format("%-" + (b + ROW_LEN) + "s", s);
            }
            String r = s.substring(b, b + ROW_LEN);
            BigDecimal limit = new BigDecimal(r.substring(59, 75).strip());
            out.add(new Row(r.substring(0, 16).strip(), r.substring(16, 26).strip(), r.substring(26, 28).strip(),
                    r.substring(28, 40).strip(), new BigDecimal(r.substring(40, 57).strip()),
                    r.substring(57, 59).strip(), limit.signum() == 0 ? null : limit, r.substring(75, 78).strip(),
                    r.substring(78, 80).strip(), r.substring(80, 88).strip(), r.substring(88, 100).strip()));
        }
        return out;
    }
}
