/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.mockito.ArgumentMatchers.anyString;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AckWarningResult;
import com.terrafortuna.wealthcore.spclient.AmendOrderResult;
import com.terrafortuna.wealthcore.spclient.BlotterPage;
import com.terrafortuna.wealthcore.spclient.CancelOrderResult;
import com.terrafortuna.wealthcore.spclient.OrderSpClient;
import com.terrafortuna.wealthcore.spclient.OrderStatus;
import java.math.BigDecimal;
import com.terrafortuna.wealthcore.spclient.SubmitOrderResult;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(OrderController.class)
class OrderControllerTest {
    static final String GT001 = """
            {"accountNo":"AC00004417","side":"B","securityId":"TFAC","quantity":1250,"orderType":"LM",
             "limitPrice":42.25,"timeInForce":"DAY","solicited":"S","enteredBy":"ADV10001","channel":"AP"}""";

    @Autowired
    MockMvc mvc;
    @MockBean
    OrderSpClient sp;

    @Test
    void acceptedOrderIs201() throws Exception {
        when(sp.submitOrder(any())).thenReturn(
                new SubmitOrderResult("O260316000000417", new SpResultCode("0000", "ORDER ACCEPTED STATUS NW")));
        mvc.perform(post("/api/orders").contentType(MediaType.APPLICATION_JSON).content(GT001)
                        .header("X-WC-Request-Id", "3f6c0d4e-1111-2222-3333-444455556666"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.orderId").value("O260316000000417"))
                .andExpect(jsonPath("$.requestId").value("3f6c0d4e-1111-2222-3333-444455556666"))
                .andExpect(jsonPath("$.suitability").value("PASSED"));
    }

    @Test
    void suitabilityWarningHoldsTheOrder() throws Exception {
        when(sp.submitOrder(any())).thenReturn(new SubmitOrderResult("O261208900000016", new SpResultCode("0000",
                "ORDER O261208900000016 ACCEPTED STATUS NW - HELD FOR ACKNOWLEDGEMENT (ORDSP007): ORD-BR-030 ORD-BR-032")));
        mvc.perform(post("/api/orders").contentType(MediaType.APPLICATION_JSON).content(GT001))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.suitability").value("HELD"))
                .andExpect(jsonPath("$.warnings[0]").value("ORD-BR-030"))
                .andExpect(jsonPath("$.warnings[1]").value("ORD-BR-032"));
    }

    @Test
    void solicitedSuitabilityFailIs422() throws Exception {
        when(sp.submitOrder(any())).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1030", "ORD-BR-030 SUITABILITY FAIL - HITS: ORD-BR-030 ORD-BR-032")));
        mvc.perform(post("/api/orders").contentType(MediaType.APPLICATION_JSON).content(GT001))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.ruleId").value("ORD-BR-030"));
    }

    @Test
    void businessRejectIs422WithRuleId() throws Exception {
        when(sp.submitOrder(any())).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1010", "ORD-BR-010 ACCOUNT AC00004417 IS NOT OPEN")));
        mvc.perform(post("/api/orders").contentType(MediaType.APPLICATION_JSON).content(GT001))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.ruleId").value("ORD-BR-010"));
    }

    @Test
    void malformedTicketIs400() throws Exception {
        mvc.perform(post("/api/orders").contentType(MediaType.APPLICATION_JSON)
                        .content(GT001.replace("AC00004417", "BAD")))
                .andExpect(status().isBadRequest());
    }

    @Test
    void statusIs200AndUnknownIs404() throws Exception {
        when(sp.orderStatus(anyString(), org.mockito.ArgumentMatchers.eq("O260316000000417"))).thenReturn(
                new OrderStatus("O260316000000417", "NW", "AC00004417", "B", "TFAC", new BigDecimal("1250.0000"),
                        "LM", new BigDecimal("42.250000"), "DAY", "2026-03-16-09.42.10.000000",
                        new SpResultCode("0000", "ORDER O260316000000417 STATUS NW")));
        when(sp.orderStatus(anyString(), org.mockito.ArgumentMatchers.eq("O000000000000000"))).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1404", "ORDSP005 ORDER O000000000000000 NOT FOUND")));
        mvc.perform(get("/api/orders/O260316000000417"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("NW"))
                .andExpect(jsonPath("$.quantity").value(1250.0));
        mvc.perform(get("/api/orders/O000000000000000")).andExpect(status().isNotFound());
    }

    @Test
    void cancelIs200AndNotCancellableIs409() throws Exception {
        when(sp.cancelOrder(anyString(), org.mockito.ArgumentMatchers.eq("O260316000000417"), anyString(), any()))
                .thenReturn(new CancelOrderResult("O260316000000417", "CX",
                        new SpResultCode("0000", "ORDER O260316000000417 CANCELLED (WAS NW)")));
        when(sp.cancelOrder(anyString(), org.mockito.ArgumentMatchers.eq("O260316000000398"), anyString(), any()))
                .thenThrow(new WcException.BusinessRule(new SpResultCode("1409",
                        "CTR-BR-003 ORDER O260316000000398 STATUS FL CANNOT BE CANCELLED")));
        String body = "{\"enteredBy\":\"ADV10001\",\"reason\":\"CLIENT REQUEST\"}";
        mvc.perform(post("/api/orders/O260316000000417/cancel").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("CX"));
        mvc.perform(post("/api/orders/O260316000000398/cancel").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.ruleId").value("CTR-BR-003"));
    }

    @Test
    void whatIfCheckIs200() throws Exception {
        when(sp.checkOrder(any())).thenReturn(new SpResultCode("0000", "ORDSP004 ALL PRE-TRADE CHECKS PASSED"));
        mvc.perform(post("/api/orders/check").contentType(MediaType.APPLICATION_JSON).content(GT001))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.resultCode").value("0000"));
    }

    @Test
    void amendIs200WithNwAndNothingToAmendIs422() throws Exception {
        when(sp.amendOrder(anyString(), org.mockito.ArgumentMatchers.eq("O260316000000417"), any(), any(), any(),
                anyString(), any())).thenReturn(new AmendOrderResult("O260316000000417", "NW",
                        new SpResultCode("0000", "ORDER O260316000000417 AMENDED (WAS SA) - BACK TO NW FOR PRE-TRADE CHECKS")));
        when(sp.amendOrder(anyString(), org.mockito.ArgumentMatchers.eq("O260316000000418"), any(), any(), any(),
                anyString(), any())).thenThrow(new WcException.BusinessRule(new SpResultCode("1001",
                        "ORDSP002 ORDER O260316000000418 NOTHING TO AMEND (SAME QTY, LIMIT AND TIF)")));
        String body = "{\"quantity\":150,\"enteredBy\":\"ADV10001\",\"reason\":\"CLIENT REQUEST\"}";
        mvc.perform(post("/api/orders/O260316000000417/amend").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("NW"));
        mvc.perform(post("/api/orders/O260316000000418/amend").contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.resultCode").value("1001"));
    }

    @Test
    void amendWithBadTifIs400() throws Exception {
        mvc.perform(post("/api/orders/O260316000000417/amend").contentType(MediaType.APPLICATION_JSON)
                .content("{\"tif\":\"XYZ\",\"enteredBy\":\"ADV10001\"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void blotterPageCarriesNextKey() throws Exception {
        var row = new BlotterPage.Row("O260316000000419", "AC00004417", "B", "TFAC", new BigDecimal("100"), "LM",
                new BigDecimal("42.25"), "DAY", "NW", "ADV10001", "202603160931");
        when(sp.blotter(anyString(), org.mockito.ArgumentMatchers.eq("A"), org.mockito.ArgumentMatchers.eq("AC00004417"),
                org.mockito.ArgumentMatchers.eq("OP"), any(), org.mockito.ArgumentMatchers.eq(1)))
                .thenReturn(new BlotterPage(java.util.List.of(row), true, "O260316000000419",
                        new SpResultCode("0000", "1 ORDERS FOR A AC00004417 - MORE AFTER O260316000000419")));
        mvc.perform(get("/api/orders/blotter").param("account", "AC00004417").param("status", "OP")
                .param("size", "1"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.orders[0].orderId").value("O260316000000419"))
                .andExpect(jsonPath("$.orders[0].limitPrice").value(42.25))
                .andExpect(jsonPath("$.more").value(true))
                .andExpect(jsonPath("$.nextKey").value("O260316000000419"));
    }

    @Test
    void blotterNeedsExactlyOneScope() throws Exception {
        mvc.perform(get("/api/orders/blotter")).andExpect(status().isBadRequest());
        mvc.perform(get("/api/orders/blotter").param("account", "A").param("enteredBy", "U"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void acknowledgeReleasesHeldOrderAndMapsRejects() throws Exception {
        when(sp.acknowledgeWarning(anyString(), org.mockito.ArgumentMatchers.eq("O261208900000016"),
                org.mockito.ArgumentMatchers.eq("ALL"), org.mockito.ArgumentMatchers.eq("C"), anyString(), any()))
                .thenReturn(new AckWarningResult("O261208900000016", 0, "WA", new SpResultCode("0000",
                        "ORDER O261208900000016 2 WARNING(S) ACKNOWLEDGED - SUITABILITY WA, RELEASED FOR ROUTING")));
        mvc.perform(post("/api/orders/O261208900000016/ack").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"ruleId\":\"ALL\",\"ackType\":\"C\",\"ackBy\":\"ADV10001\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.remaining").value(0))
                .andExpect(jsonPath("$.suitResult").value("WA"))
                .andExpect(jsonPath("$.released").value(true));
        when(sp.acknowledgeWarning(anyString(), org.mockito.ArgumentMatchers.eq("O261208900000017"), any(),
                anyString(), anyString(), any())).thenThrow(new WcException.BusinessRule(new SpResultCode("1409",
                "ORDSP007 ORDER O261208900000017 WARNINGS ARE ALREADY ACKNOWLEDGED")));
        mvc.perform(post("/api/orders/O261208900000017/ack").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"ackType\":\"R\",\"ackBy\":\"ADV10001\",\"text\":\"CLIENT HAS SPECULATIVE SLEEVE\"}"))
                .andExpect(status().isConflict());
        mvc.perform(post("/api/orders/O261208900000017/ack").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"ackType\":\"X\",\"ackBy\":\"ADV10001\"}"))
                .andExpect(status().isBadRequest());
    }
}
