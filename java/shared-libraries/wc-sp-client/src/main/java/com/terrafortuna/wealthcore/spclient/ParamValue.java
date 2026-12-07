/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;
import java.math.BigDecimal;

/** REFSP014 parameter value effective on the as-of date (REF-BR-040), with its range (yyyyMMdd) and approver. */
public record ParamValue(String paramId, String asOf, BigDecimal value, String effFrom, String effTo,
        String approvedBy, String description, SpResultCode result) {
}
