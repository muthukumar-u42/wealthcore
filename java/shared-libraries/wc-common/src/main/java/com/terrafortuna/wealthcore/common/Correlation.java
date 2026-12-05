/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.common;

import java.util.UUID;

/** JV-005 request headers. The request id is the idempotency key passed to the SP request_id. */
public final class Correlation {
    public static final String CORRELATION_HEADER = "X-WC-Correlation-Id";
    public static final String REQUEST_HEADER = "X-WC-Request-Id";

    private Correlation() {
    }

    public static String newId() {
        return UUID.randomUUID().toString();
    }

    /** Use the caller's id when present and well formed, else mint one. */
    public static String orNew(String header) {
        if (header != null) {
            try {
                return UUID.fromString(header.strip()).toString();
            } catch (IllegalArgumentException ignored) {
                // fall through
            }
        }
        return newId();
    }
}
