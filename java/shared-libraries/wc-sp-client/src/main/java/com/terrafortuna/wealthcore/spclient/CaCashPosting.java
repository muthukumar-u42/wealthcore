/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;

/**
 * CSHSP004 corporate-action cash posting (CPA-BR-050): the movement id written to CSH_MOVEMENT and the free-cash
 * and available balances after the credit. A replay of the same request id returns the original posting.
 */
public record CaCashPosting(String moveId, BigDecimal cashAfter, BigDecimal availableAfter, SpResultCode result) {
}
