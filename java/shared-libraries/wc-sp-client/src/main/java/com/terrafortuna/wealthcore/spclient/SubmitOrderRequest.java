/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import java.math.BigDecimal;

/** ORDSP001 input (parameter list ORDCSP01). requestId is the idempotency key (WC-SP-004). */
public record SubmitOrderRequest(String requestId, String accountNo, String side, String securityId,
                                 BigDecimal qty, String orderType, BigDecimal limitPrice, String tif,
                                 String solicited, String enteredBy, String channel) {
}
