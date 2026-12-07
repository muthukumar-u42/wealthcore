/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import java.math.BigDecimal;

/** Pre-trade charges body (TRDSP006); bonds: quantity = face amount, price = percent of par. */
public record ChargesRequest(@NotBlank String accountNo, @NotBlank String securityId,
        @NotBlank @Pattern(regexp = "[BS]") String side,
        @NotNull @DecimalMin(value = "0", inclusive = false) BigDecimal quantity,
        @NotNull @DecimalMin(value = "0", inclusive = false) BigDecimal price, BigDecimal accruedInterest,
        @NotBlank @Pattern(regexp = "\\d{8}") String tradeDate, String scheduleId, boolean eDelivery,
        BigDecimal householdAum) {
}
