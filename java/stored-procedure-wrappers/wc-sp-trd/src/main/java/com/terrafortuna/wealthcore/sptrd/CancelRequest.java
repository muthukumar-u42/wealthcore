/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** TR06 maker body: type C cancel / R cancel + rebill, maker user id and role, reason code and text. */
public record CancelRequest(@NotBlank @Pattern(regexp = "[CR]") String type, @NotBlank @Size(max = 8) String maker,
        @NotBlank @Size(max = 8) String makerRole, @NotBlank @Size(max = 4) String reasonCode,
        @Size(max = 60) String reasonText) {
}
