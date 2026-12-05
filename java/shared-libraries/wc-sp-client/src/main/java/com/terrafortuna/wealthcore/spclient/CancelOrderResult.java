/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** ORDSP003 cancel result: the order status after the call (CX when cancelled). */
public record CancelOrderResult(String orderId, String status, SpResultCode result) {
}
