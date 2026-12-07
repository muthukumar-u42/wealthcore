/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spclient;

import com.terrafortuna.wealthcore.common.SpResultCode;

/** TRDSP002 confirm reprint request (TR05): queued reprint id and the confirm number it reproduces. */
public record ReprintResult(String tradeId, String reprintId, String confirmNo, SpResultCode result) {
}
