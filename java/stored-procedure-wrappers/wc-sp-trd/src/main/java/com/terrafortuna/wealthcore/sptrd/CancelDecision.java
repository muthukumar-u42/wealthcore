/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** TR07 checker body: decision A approve / R reject (text required on reject, checked by TRDSP004). */
public record CancelDecision(@NotBlank @Pattern(regexp = "[AR]") String decision,
        @NotBlank @Size(max = 8) String checker, @NotBlank @Size(max = 8) String checkerRole,
        @Size(max = 60) String text) {
}
