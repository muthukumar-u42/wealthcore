/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.TradeBlotterPage;
import com.terrafortuna.wealthcore.spclient.TradeInfo;
import com.terrafortuna.wealthcore.spclient.TradeSpClient;
import java.math.BigDecimal;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(TradeController.class)
class TradeControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    TradeSpClient sp;

    static TradeInfo gt001() {
        // TRD-EX-1: fills 500@42.15, 450@42.18, 300@42.20 -> avg 42.172800, principal 52,716.00, net 52,843.72
        return new TradeInfo("WC20260316ORD0000417", "O260316000000417", "AC00004417", "B", "TFAC", "TFAC",
                "20260316", "20260317", new BigDecimal("1250.0000"), new BigDecimal("42.172800"),
                new BigDecimal("52716.00"), BigDecimal.ZERO.setScale(2), new BigDecimal("127.72"),
                BigDecimal.ZERO.setScale(2), BigDecimal.ZERO.setScale(2), BigDecimal.ZERO.setScale(2),
                new BigDecimal("52843.72"), "JP", "GLX", "C26031600417", "", "", "ADV10001",
                new SpResultCode("0000", "TRADE WC20260316ORD0000417 B TFAC NET 52843.72 STATUS JP STAGE GLX"));
    }

    @Test
    void inquiryIs200WithChargesTotal() throws Exception {
        when(sp.trade(anyString(), eq("WC20260316ORD0000417"))).thenReturn(gt001());
        mvc.perform(get("/api/trades/WC20260316ORD0000417"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.avgPrice").value(42.1728))
                .andExpect(jsonPath("$.netAmount").value(52843.72))
                .andExpect(jsonPath("$.totalCharges").value(127.72))
                .andExpect(jsonPath("$.confirmNo").value("C26031600417"))
                .andExpect(jsonPath("$.cancelRecord").value(false));
    }

    @Test
    void unknownTradeIs404() throws Exception {
        when(sp.trade(anyString(), eq("WC00000000TRD0000000"))).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1404", "TRDSP001 TRADE WC00000000TRD0000000 NOT FOUND")));
        mvc.perform(get("/api/trades/WC00000000TRD0000000")).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.resultCode").value("1404"));
    }

    @Test
    void blotterByAccountOrAdvisorAndBadFilter() throws Exception {
        var row = new TradeBlotterPage.Row("WC20260316ORD0000417", "20260316", "AC00004417", "B", "TFAC",
                new BigDecimal("1250.0000"), new BigDecimal("52843.72"), "JP", "GLX", "20260317", "");
        when(sp.blotter(anyString(), eq("A"), eq("AC00004417"), any(), any(), any(), any(), anyInt()))
                .thenReturn(new TradeBlotterPage(List.of(row), true, "20260316WC20260316ORD0000417",
                        new SpResultCode("0000", "1 TRADES FOR A AC00004417 - MORE AFTER ...")));
        mvc.perform(get("/api/trades").param("account", "AC00004417").param("size", "1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.rows[0].tradeId").value("WC20260316ORD0000417"))
                .andExpect(jsonPath("$.more").value(true))
                .andExpect(jsonPath("$.nextKey").value("20260316WC20260316ORD0000417"));
        when(sp.blotter(anyString(), eq("V"), eq("ADV10001"), any(), any(), any(), any(), anyInt()))
                .thenThrow(new WcException.BusinessRule(new SpResultCode("1001", "DATE FROM IS AFTER DATE TO")));
        mvc.perform(get("/api/trades").param("advisor", "ADV10001").param("from", "20260320").param("to", "20260316"))
                .andExpect(status().isBadRequest());
    }
}
