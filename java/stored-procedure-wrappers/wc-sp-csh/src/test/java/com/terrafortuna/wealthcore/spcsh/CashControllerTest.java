/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcsh;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.CashBalance;
import com.terrafortuna.wealthcore.spclient.CashSpClient;
import com.terrafortuna.wealthcore.spclient.WithdrawalCheck;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(CashController.class)
class CashControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    CashSpClient sp;

    static BigDecimal bd(String s) {
        return new BigDecimal(s);
    }

    @Test
    void balancesReturnBucketsAndAvailable() throws Exception {
        when(sp.balances(anyString(), eq("AC00004417"), isNull())).thenReturn(new CashBalance("AC00004417",
                "2026-03-17", bd("0.00"), bd("7156.28"), bd("0.00"), bd("0.00"), bd("0.00"), bd("0.00"),
                bd("7156.28"), new SpResultCode("0000", "ACCOUNT AC00004417 AVAILABLE 7156.28")));
        mvc.perform(get("/api/cash/AC00004417/balances"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.sweep").value(7156.28))
                .andExpect(jsonPath("$.available").value(7156.28));
    }

    @Test
    void unknownAccountIs404() throws Exception {
        when(sp.balances(anyString(), eq("NOPE000000"), any())).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1404", "CSH ACCOUNT NOPE000000 NOT FOUND")));
        mvc.perform(get("/api/cash/NOPE000000/balances")).andExpect(status().isNotFound());
    }

    @Test
    void amountAboveAvailableIs422WithTheAvailableAmount() throws Exception {
        when(sp.availableToWithdraw(anyString(), eq("AC00004417"), any())).thenReturn(new WithdrawalCheck(
                "AC00004417", bd("70000"), bd("60000.00"), false, "",
                new SpResultCode("1422", "CSH-BR-030 REQUESTED 70000.00 EXCEEDS AVAILABLE 60000.00")));
        mvc.perform(get("/api/cash/AC00004417/available-to-withdraw").param("amount", "70000"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.available").value(60000.00))
                .andExpect(jsonPath("$.ruleId").value("CSH-BR-030"))
                .andExpect(jsonPath("$.allowed").value(false));
    }

    @Test
    void withinAvailableIs200() throws Exception {
        when(sp.availableToWithdraw(anyString(), eq("AC00003388"), any())).thenReturn(new WithdrawalCheck(
                "AC00003388", bd("100"), bd("5000.00"), false, "",
                new SpResultCode("0000", "ACCOUNT AC00003388 AVAILABLE TO WITHDRAW 5000.00")));
        mvc.perform(get("/api/cash/AC00003388/available-to-withdraw").param("amount", "100"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.allowed").value(true));
    }
}
