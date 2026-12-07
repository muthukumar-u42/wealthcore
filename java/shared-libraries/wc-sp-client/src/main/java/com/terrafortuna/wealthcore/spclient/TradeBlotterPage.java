/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * TRDSP005 trade blotter page, newest trade date first. {@code nextKey} (trade date + trade id) is the after key
 * for the next page while {@code more} is true (keyset paging, stable while the nightly mirror adds trades).
 */
public record TradeBlotterPage(List<Row> rows, boolean more, String nextKey, SpResultCode result) {
    /** One blotter line; dates yyyyMMdd, settle date blank until known, reversal C = cancel record. */
    public record Row(String tradeId, String tradeDate, String accountNo, String side, String securityId,
            BigDecimal filledQty, BigDecimal netAmount, String status, String stage, String settleDate,
            String reversalInd) {
    }

    static final int ROW_LEN = 100;

    /** Parses the fixed 100-byte rows of p_rows (layout in TRDSP005). */
    static List<Row> parse(String raw, int count) {
        List<Row> out = new ArrayList<>();
        String s = raw == null ? "" : raw;
        if (s.length() < count * ROW_LEN) {
            s = String.format("%-" + (count * ROW_LEN) + "s", s);
        }
        for (int i = 0; i < count; i++) {
            String r = s.substring(i * ROW_LEN, (i + 1) * ROW_LEN);
            out.add(new Row(r.substring(0, 20).strip(), r.substring(20, 28).strip(), r.substring(28, 38).strip(),
                    r.substring(38, 40).strip(), r.substring(40, 52).strip(),
                    new BigDecimal(r.substring(52, 69).strip()), new BigDecimal(r.substring(69, 86).strip()),
                    r.substring(86, 88).strip(), r.substring(88, 91).strip(), r.substring(91, 99).strip(),
                    r.substring(99, 100).strip()));
        }
        return out;
    }
}
