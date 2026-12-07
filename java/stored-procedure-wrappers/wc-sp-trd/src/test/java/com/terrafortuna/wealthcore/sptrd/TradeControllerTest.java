/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.CancelRequestResult;
import com.terrafortuna.wealthcore.spclient.ChargesWhatIf;
import com.terrafortuna.wealthcore.spclient.ReprintResult;
import com.terrafortuna.wealthcore.spclient.TradeBlotterPage;
import com.terrafortuna.wealthcore.spclient.TradeInfo;
import com.terrafortuna.wealthcore.spclient.TradeSpClient;
import java.math.BigDecimal;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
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

    @Test
    void makerRequestIs201PendingAndBadBodyIs400() throws Exception {
        when(sp.requestCancel(anyString(), eq("WC20260316ORD0000417"), eq("C"), eq("OPS01"), eq("TRD-OPS"),
                eq("ERRB"), any())).thenReturn(new CancelRequestResult("CX20260318000001", "WC20260316ORD0000417",
                        "PE", new SpResultCode("0000", "CANCEL REQUEST CX20260318000001 (C) ... PENDING CHECKER")));
        mvc.perform(post("/api/trades/WC20260316ORD0000417/cancel-requests").contentType(MediaType.APPLICATION_JSON)
                .content("{\"type\":\"C\",\"maker\":\"OPS01\",\"makerRole\":\"TRD-OPS\","
                        + "\"reasonCode\":\"ERRB\",\"reasonText\":\"WRONG ACCOUNT\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.cancelRequestId").value("CX20260318000001"))
                .andExpect(jsonPath("$.status").value("PE"));
        mvc.perform(post("/api/trades/WC20260316ORD0000417/cancel-requests").contentType(MediaType.APPLICATION_JSON)
                .content("{\"type\":\"X\",\"maker\":\"OPS01\",\"makerRole\":\"TRD-OPS\",\"reasonCode\":\"ERRB\"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void checkerSameAsMakerIs403AndApproveIs200() throws Exception {
        when(sp.decideCancel(anyString(), eq("CX20260318000001"), eq("A"), eq("OPS01"), any(), any()))
                .thenThrow(new WcException.BusinessRule(new SpResultCode("1403",
                        "CTR-BR-020 CHECKER OPS01 IS THE MAKER OF CX20260318000001 - SEGREGATION OF DUTIES")));
        mvc.perform(post("/api/trades/cancel-requests/CX20260318000001/decision")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"decision\":\"A\",\"checker\":\"OPS01\",\"checkerRole\":\"TRD-SUP\"}"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.ruleId").value("CTR-BR-020"));
        when(sp.decideCancel(anyString(), eq("CX20260318000001"), eq("A"), eq("SUP01"), any(), any()))
                .thenReturn(new CancelRequestResult("CX20260318000001", "WC20260316ORD0000417", "AP",
                        new SpResultCode("0000", "CANCEL REQUEST CX20260318000001 APPROVED BY SUP01")));
        mvc.perform(post("/api/trades/cancel-requests/CX20260318000001/decision")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"decision\":\"A\",\"checker\":\"SUP01\",\"checkerRole\":\"TRD-SUP\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("AP"))
                .andExpect(jsonPath("$.tradeId").value("WC20260316ORD0000417"));
    }

    @Test
    void chargesWhatIfIs200AndBadSideIs400() throws Exception {
        when(sp.charges(anyString(), any())).thenReturn(new ChargesWhatIf(new BigDecimal("94720.00"),
                new BigDecimal("169.72"), new BigDecimal("2.64"), new BigDecimal("0.14"), BigDecimal.ZERO.setScale(2),
                new BigDecimal("94547.50"), "", "EQ-STD-0", "EQ", new SpResultCode("0000", "S TFAC (EQ) ...")));
        mvc.perform(post("/api/trades/charges-what-if").contentType(MediaType.APPLICATION_JSON)
                .content("{\"accountNo\":\"AC00003388\",\"securityId\":\"TFAC\",\"side\":\"S\",\"quantity\":800,"
                        + "\"price\":118.40,\"tradeDate\":\"20260316\",\"eDelivery\":true}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.totalCharges").value(172.50))
                .andExpect(jsonPath("$.netAmount").value(94547.50))
                .andExpect(jsonPath("$.waiverCode").doesNotExist());
        mvc.perform(post("/api/trades/charges-what-if").contentType(MediaType.APPLICATION_JSON)
                .content("{\"accountNo\":\"AC00003388\",\"securityId\":\"TFAC\",\"side\":\"X\",\"quantity\":800,"
                        + "\"price\":118.40,\"tradeDate\":\"20260316\"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void reprintIs202AndUnconfirmedIs409() throws Exception {
        when(sp.reprint(anyString(), eq("WC20260316ORD0000417"), eq("SVC01"), eq("M"))).thenReturn(
                new ReprintResult("WC20260316ORD0000417", "RP20260318000001", "C26031600417",
                        new SpResultCode("0000", "REPRINT RP20260318000001 OF TRADE CONFIRM C26031600417 QUEUED (M)")));
        mvc.perform(post("/api/trades/WC20260316ORD0000417/confirm-reprints").contentType(MediaType.APPLICATION_JSON)
                .content("{\"requestedBy\":\"SVC01\",\"delivery\":\"M\"}"))
                .andExpect(status().isAccepted())
                .andExpect(jsonPath("$.reprintId").value("RP20260318000001"))
                .andExpect(jsonPath("$.confirmNo").value("C26031600417"));
        when(sp.reprint(anyString(), eq("WC20260318ORD0000999"), anyString(), anyString())).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1409",
                        "TRD-BR-050 TRADE WC20260318ORD0000999 HAS NO CONFIRM YET (ISSUED BY T+1)")));
        mvc.perform(post("/api/trades/WC20260318ORD0000999/confirm-reprints").contentType(MediaType.APPLICATION_JSON)
                .content("{\"requestedBy\":\"SVC01\",\"delivery\":\"E\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.ruleId").value("TRD-BR-050"));
    }
}
