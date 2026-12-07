/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.util.Arrays;
import java.util.List;

/**
 * ORDSP001 output: order id (blank when rejected) and the WC-SP-002 result. When the ORDB1100
 * suitability engine (ORD-BR-030..036) warns, the order is stored in status NW but held until every
 * warning is acknowledged through ORDSP007; a solicited fail rejects with code 1030..1036.
 */
public record SubmitOrderResult(String orderId, SpResultCode result) {
    private static final String HELD = "HELD FOR ACKNOWLEDGEMENT (ORDSP007):";
    private static final String HITS = "HITS:";

    /** True when the order was accepted but needs suitability acknowledgements (ORD-BR-030 WH). */
    public boolean heldForAcknowledgement() {
        return result.ok() && result.message().contains(HELD);
    }

    /** Suitability rule ids the SP reported (warnings for a held order, all hits for a fail). */
    public List<String> suitabilityHits() {
        String m = result.message();
        int i = m.indexOf(HELD);
        int from = i >= 0 ? i + HELD.length() : m.indexOf(HITS) >= 0 ? m.indexOf(HITS) + HITS.length() : -1;
        if (from < 0) {
            return List.of();
        }
        return Arrays.stream(m.substring(from).trim().split("\\s+")).filter(s -> s.matches("ORD-BR-\\d{3}"))
                .toList();
    }
}
