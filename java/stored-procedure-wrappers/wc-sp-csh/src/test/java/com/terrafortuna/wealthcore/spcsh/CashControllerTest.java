/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcsh;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyBoolean;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.CaCashPosting;
import com.terrafortuna.wealthcore.spclient.CashBalance;
import com.terrafortuna.wealthcore.spclient.CashSpClient;
import com.terrafortuna.wealthcore.spclient.WireApproval;
import com.terrafortuna.wealthcore.spclient.WireRequest;
import com.terrafortuna.wealthcore.spclient.WithdrawalCheck;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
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

    @Test
    void wireRequestIs201WithCallbackRequirement() throws Exception {
        when(sp.requestWire(anyString(), eq("AC00006120"), any(), any(), any(), anyBoolean(), any(), eq("MAKER01")))
                .thenReturn(new WireRequest("WR0000000001", "PENDING", true, 1,
                        new SpResultCode("0000", "WIRE WR0000000001 PENDING CHECKERS 1 CALL-BACK Y AML-REVIEW N")));
        mvc.perform(post("/api/cash/AC00006120/wires").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"amount\":75000,\"beneficiaryId\":\"BEN0001\",\"beneAdded\":\"20261201\","
                                + "\"maker\":\"MAKER01\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.callbackRequired").value(true))
                .andExpect(jsonPath("$.checkersRequired").value(1));
    }

    @Test
    void makerApprovingOwnWireIs403() throws Exception {
        when(sp.approveWire(anyString(), eq("WR0000000001"), eq("MAKER01"), anyBoolean())).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1030", "CSH-BR-031 MAKER CANNOT APPROVE OWN WIRE")));
        mvc.perform(post("/api/cash/wires/WR0000000001/approve").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"checker\":\"MAKER01\",\"callbackDone\":true}"))
                .andExpect(status().isForbidden())
                .andExpect(jsonPath("$.ruleId").value("CSH-BR-031"));
    }

    @Test
    void caCashPostingIs201WithMovementAndBalances() throws Exception {
        when(sp.postCaCash(anyString(), eq("AC00009011"), eq("CA0001"), any(), isNull(), isNull()))
                .thenReturn(new CaCashPosting("M260325S0000006", bd("228.00"), bd("5228.00"),
                        new SpResultCode("0000", "CA CASH M260325S0000006 CDIV 228.00 POSTED TO AC00009011")));
        mvc.perform(post("/api/cash/AC00009011/ca-postings").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"eventId\":\"CA0001\",\"amount\":228.00}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.moveId").value("M260325S0000006"))
                .andExpect(jsonPath("$.availableAfter").value(5228.00));
    }

    @Test
    void heldShortEntitlementIs422() throws Exception {
        when(sp.postCaCash(anyString(), eq("AC00009012"), eq("CA0001"), any(), any(), any())).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1451",
                        "CPA-BR-051 ENTITLEMENT HELD-SHORT FOR EVENT CA0001 - PAYMENT HELD")));
        mvc.perform(post("/api/cash/AC00009012/ca-postings").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"eventId\":\"CA0001\",\"amount\":300.00}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.ruleId").value("CPA-BR-051"));
    }

    @Test
    void checkerApprovalIs200() throws Exception {
        when(sp.approveWire(anyString(), eq("WR0000000001"), eq("CHECK01"), eq(true))).thenReturn(new WireApproval(
                "WR0000000001", "APPROVED", new SpResultCode("0000", "WIRE WR0000000001 APPROVED FOR RELEASE")));
        mvc.perform(post("/api/cash/wires/WR0000000001/approve").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"checker\":\"CHECK01\",\"callbackDone\":true}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.released").value(true));
    }
}
