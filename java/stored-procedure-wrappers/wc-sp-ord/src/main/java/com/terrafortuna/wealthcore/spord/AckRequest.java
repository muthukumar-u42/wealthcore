/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * Body of POST /api/orders/{orderId}/ack (ORDSP007). ruleId one ORD-BR-03x warning or ALL (default);
 * ackType C client acknowledgement (unsolicited order) or R advisor rationale (solicited, text required).
 */
public record AckRequest(@Pattern(regexp = "ALL|ORD-BR-0\\d\\d") String ruleId,
        @NotBlank @Pattern(regexp = "[CR]") String ackType,
        @NotBlank @Size(max = 8) String ackBy,
        @Size(max = 120) String text) {
}
