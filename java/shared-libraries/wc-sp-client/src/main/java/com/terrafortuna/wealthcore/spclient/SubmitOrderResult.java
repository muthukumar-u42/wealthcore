/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** ORDSP001 output: order id (blank when rejected) and the WC-SP-002 result. */
public record SubmitOrderResult(String orderId, SpResultCode result) {
}
