/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** TR05 body: who asks for the reprint and how it is delivered (M mail / E e-delivery). */
public record ReprintRequest(@NotBlank @Size(max = 8) String requestedBy,
        @NotBlank @Pattern(regexp = "[ME]") String delivery) {
}
