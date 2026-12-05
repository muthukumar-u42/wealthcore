/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;

/** ORDSP005 order status inquiry result. */
public record OrderStatus(String orderId, String status, String accountNo, String side, String securityId,
        BigDecimal quantity, String orderType, BigDecimal limitPrice, String timeInForce, String createdTs,
        SpResultCode result) {
}
