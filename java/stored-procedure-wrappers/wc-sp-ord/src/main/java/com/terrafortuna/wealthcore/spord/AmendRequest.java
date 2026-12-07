/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.PositiveOrZero;
import jakarta.validation.constraints.Size;
import java.math.BigDecimal;

/**
 * Body of POST /api/orders/{orderId}/amend (ORDSP002). A null / zero quantity or limit price and a blank TIF keep the
 * order's current value; at least one must change.
 */
public record AmendRequest(@PositiveOrZero BigDecimal quantity, @PositiveOrZero BigDecimal limitPrice,
        @Pattern(regexp = "^$|DAY|GTC|IOC|FOK") String tif, @NotBlank @Size(max = 8) String enteredBy,
        @Size(max = 40) String reason) {
}
