/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import java.math.BigDecimal;
import java.util.ArrayDeque;
import java.util.Deque;
import org.junit.jupiter.api.Test;

/** Retry / mapping rules (JV-SP-02) without a database: callOnce is stubbed. */
class OrderSpClientTest {
    static class Stub extends OrderSpClient {
        final Deque<SubmitOrderResult> answers = new ArrayDeque<>();
        int calls;
        String lastRequestId;

        Stub() {
            super(null, "wcl_ord");
        }

        @Override
        public SubmitOrderResult callOnce(SubmitOrderRequest r) {
            calls++;
            lastRequestId = r.requestId();
            return answers.pop();
        }
    }

    static SubmitOrderRequest req() {
        return new SubmitOrderRequest("11111111-2222-3333-4444-555555555555", "AC00004417", "B", "TFAC",
                new BigDecimal("1250"), "LM", new BigDecimal("42.25"), "DAY", "S", "ADV10001", "AP");
    }

    @Test
    void technicalFailureRetriedWithSameRequestId() {
        Stub s = new Stub();
        s.answers.add(new SubmitOrderResult("", new SpResultCode("8002", "WC-SP-002 SQL ERROR")));
        s.answers.add(new SubmitOrderResult("O260316000000417", new SpResultCode("0000", "ORDER ACCEPTED")));
        SubmitOrderResult r = s.submitOrder(req());
        assertThat(r.orderId()).isEqualTo("O260316000000417");
        assertThat(s.calls).isEqualTo(2);
        assertThat(s.lastRequestId).isEqualTo(req().requestId());
    }

    @Test
    void businessRejectNotRetried() {
        Stub s = new Stub();
        s.answers.add(new SubmitOrderResult("", new SpResultCode("1010", "ORD-BR-010 ACCOUNT NOT OPEN")));
        assertThatThrownBy(() -> s.submitOrder(req()))
                .isInstanceOf(WcException.BusinessRule.class)
                .extracting(e -> ((WcException.BusinessRule) e).ruleId()).isEqualTo("ORD-BR-010");
        assertThat(s.calls).isEqualTo(1);
    }

    @Test
    void technicalGivesUpAfterThreeAttempts() {
        Stub s = new Stub();
        for (int i = 0; i < 3; i++) {
            s.answers.add(new SubmitOrderResult("", new SpResultCode("8001", "WC-SP-002 CONNECT FAILED")));
        }
        assertThatThrownBy(() -> s.submitOrder(req())).isInstanceOf(WcException.Technical.class);
        assertThat(s.calls).isEqualTo(OrderSpClient.MAX_ATTEMPTS);
    }

    @Test
    void parsesSuitabilityHoldAndFailHits() {
        var held = new SubmitOrderResult("O261208900000016", new SpResultCode("0000",
                "ORDER O261208900000016 ACCEPTED STATUS NW - HELD FOR ACKNOWLEDGEMENT (ORDSP007): ORD-BR-030 ORD-BR-032"));
        assertThat(held.heldForAcknowledgement()).isTrue();
        assertThat(held.suitabilityHits()).containsExactly("ORD-BR-030", "ORD-BR-032");
        var fail = new SubmitOrderResult("", new SpResultCode("1030",
                "ORD-BR-030 SUITABILITY FAIL - HITS: ORD-BR-030 ORD-BR-032"));
        assertThat(fail.heldForAcknowledgement()).isFalse();
        assertThat(fail.result().ruleId()).isEqualTo("ORD-BR-030");
        assertThat(fail.suitabilityHits()).containsExactly("ORD-BR-030", "ORD-BR-032");
        var plain = new SubmitOrderResult("O1", new SpResultCode("0000", "ORDER O1 ACCEPTED STATUS NW"));
        assertThat(plain.heldForAcknowledgement()).isFalse();
        assertThat(plain.suitabilityHits()).isEmpty();
    }
}
