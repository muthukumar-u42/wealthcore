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
                .andExpect(jsonPath("$.requestId").value("3f6c0d4e-1111-2222-3333-444455556666"));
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
}
