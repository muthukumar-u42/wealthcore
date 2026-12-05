/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Body of POST /api/orders/{orderId}/cancel (ORDSP003). */
public record CancelRequest(@NotBlank @Size(max = 8) String enteredBy, @Size(max = 40) String reason) {
}
