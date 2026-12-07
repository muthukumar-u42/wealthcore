/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcli;

/** CL08 body: whether the final check for the residual cash has been issued, and the servicing user. */
public record ClosureRequest(boolean finalCheckIssued, String user) {
}
