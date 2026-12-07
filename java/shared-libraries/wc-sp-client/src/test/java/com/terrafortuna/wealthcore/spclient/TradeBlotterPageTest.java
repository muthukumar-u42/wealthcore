/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

class TradeBlotterPageTest {
    /** Builds one TRDSP005 100-byte row exactly as the COBOL edit pictures lay it out. */
    static String row(String id, String date, String acct, String side, String sec, String qty, String net,
            String st, String stage, String settle, String rev) {
        String r = String.format("%-20s%-8s%-10s%-2s%-12s%17s%17s%-2s%-3s%-8s%-1s", id, date, acct, side, sec, qty,
                net, st, stage, settle, rev);
        assertThat(r).hasSize(100);
        return r;
    }

    @Test
    void parsesRowsIncludingTrimmedTrailingBlanksAndNegativeNet() {
        String raw = row("WC20260316ORD0000417", "20260316", "AC00004417", "B", "TFAC", "000000001250.0000",
                "0000000052843.72", "JP", "GLX", "20260317", "")
                + row("WC20260317TRD0003", "20260317", "AC00004417", "S", "TFAC", "000000001250.0000",
                        "-0000000052843.72", "BK", "", "", "C").stripTrailing();
        var rows = TradeBlotterPage.parse(raw, 2);
        assertThat(rows).hasSize(2);
        assertThat(rows.get(0).filledQty()).isEqualByComparingTo("1250");
        assertThat(rows.get(0).netAmount()).isEqualByComparingTo("52843.72");
        assertThat(rows.get(0).settleDate()).isEqualTo("20260317");
        assertThat(rows.get(1).netAmount()).isEqualByComparingTo("-52843.72");
        assertThat(rows.get(1).reversalInd()).isEqualTo("C");
        assertThat(rows.get(1).stage()).isEmpty();
        assertThat(TradeBlotterPage.parse(null, 0)).isEmpty();
    }
}
