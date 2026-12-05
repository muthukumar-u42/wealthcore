/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.OrderSpClient;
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
}
