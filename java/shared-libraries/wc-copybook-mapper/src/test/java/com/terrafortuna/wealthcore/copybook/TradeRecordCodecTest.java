/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.copybook;

import static org.assertj.core.api.Assertions.assertThat;

import java.math.BigDecimal;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Map;
import org.junit.jupiter.api.Test;

/**
 * GT-001 booked trade image (written by TRDB2500 in the golden run, JTRDAVGP TRDOUT) decoded with the
 * real WCTRDREC copybook: values must equal golden-values.json, and encode(decode(x)) == x byte for byte.
 */
class TradeRecordCodecTest {
    private static Path root() {
        return Path.of(System.getProperty("wc.root", "../../.."));
    }

    private static Copybook trdrec() throws Exception {
        return Copybook.load(root().resolve("mainframe/copybooks/WCTRDREC.cpy"));
    }

    private static byte[] image() throws Exception {
        try (var in = TradeRecordCodecTest.class.getResourceAsStream("/gt001-booked.bin")) {
            return in.readAllBytes();
        }
    }

    @Test
    void layoutIs3000Bytes() throws Exception {
        assertThat(trdrec().length()).isEqualTo(3000);
    }

    @Test
    @SuppressWarnings("unchecked")
    void decodesGt001GoldenValues() throws Exception {
        Map<String, Object> r = new RecordCodec(trdrec()).decode(image());
        Map<String, Object> hdr = (Map<String, Object>) r.get("TR-HEADER");
        assertThat(((String) hdr.get("TR-TRADE-ID")).trim()).isEqualTo("WC20260316ORD0000417");
        Map<String, Object> trd = (Map<String, Object>) r.get("TR-TRD-SECTION");
        assertThat((BigDecimal) trd.get("TR-AVG-PRICE")).isEqualByComparingTo("42.1728");
        assertThat((BigDecimal) trd.get("TR-PRINCIPAL")).isEqualByComparingTo("52716.00");
        assertThat((BigDecimal) trd.get("TR-COMMISSION")).isEqualByComparingTo("127.72");
        assertThat((BigDecimal) trd.get("TR-NET-AMOUNT")).isEqualByComparingTo("52843.72");
        List<Map<String, Object>> splits = (List<Map<String, Object>>) trd.get("TR-ADV-SPLIT");
        assertThat((BigDecimal) splits.get(0).get("TR-ADV-CREDIT-AMT")).isEqualByComparingTo("76.63");
        assertThat((BigDecimal) splits.get(1).get("TR-ADV-CREDIT-AMT")).isEqualByComparingTo("51.09");
    }

    @Test
    void roundTripsByteForByte() throws Exception {
        RecordCodec codec = new RecordCodec(trdrec());
        byte[] img = image();
        assertThat(codec.encode(codec.decode(img), null)).isEqualTo(img);
    }

    @Test
    void negativePackedAndSignSeparate() throws Exception {
        Copybook cb = Copybook.parse(List.of(
                "       01  T-REC.",
                "           05  T-AMT        PIC S9(7)V99 COMP-3.",
                "           05  T-QTY        PIC S9(5)V9(2) SIGN LEADING SEPARATE.",
                "           05  T-CNT        PIC S9(4) COMP.",
                "           05  FILLER       PIC X(3)."));
        RecordCodec c = new RecordCodec(cb);
        byte[] b = c.encode(Map.of("T-AMT", new BigDecimal("-4162.81"), "T-QTY", new BigDecimal("-12.5"),
                "T-CNT", BigDecimal.valueOf(-3)), null);
        assertThat(b).hasSize(cb.length());
        Map<String, Object> d = c.decode(b);
        assertThat((BigDecimal) d.get("T-AMT")).isEqualByComparingTo("-4162.81");
        assertThat((BigDecimal) d.get("T-QTY")).isEqualByComparingTo("-12.50");
        assertThat((BigDecimal) d.get("T-CNT")).isEqualByComparingTo("-3");
        assertThat(Files.exists(root().resolve("mainframe/copybooks"))).isTrue();
    }
}
