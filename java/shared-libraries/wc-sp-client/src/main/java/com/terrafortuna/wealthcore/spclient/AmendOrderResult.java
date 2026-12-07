/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** ORDSP002 amend result: the order status after the call (NW when amended - back to the pre-trade checks). */
public record AmendOrderResult(String orderId, String status, SpResultCode result) {
}
