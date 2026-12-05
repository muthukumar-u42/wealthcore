/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import java.math.BigDecimal;

/**
 * Order ticket JSON. Only shape checks here: every business rule (ORD-BR-001/002/003/010/012...)
 * runs on the mainframe inside ORDSP001 (ORD.md: "Every order goes through ORDSP001").
 */
public record OrderTicket(
        @NotBlank @Pattern(regexp = "AC\\d{8}|ERR\\d{5}") String accountNo,
        @NotBlank @Pattern(regexp = "B|S|SS|BC") String side,
        @NotBlank String securityId,
        @NotNull BigDecimal quantity,
        @NotBlank @Pattern(regexp = "MK|LM|ST|SL") String orderType,
        BigDecimal limitPrice,
        @NotBlank @Pattern(regexp = "DAY|GTC|IOC|FOK") String timeInForce,
        @NotBlank @Pattern(regexp = "S|U") String solicited,
        @NotBlank String enteredBy,
        @NotBlank String channel) {
}
