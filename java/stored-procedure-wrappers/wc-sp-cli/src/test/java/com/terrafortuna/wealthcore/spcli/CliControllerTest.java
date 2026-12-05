/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcli;

import static org.mockito.ArgumentMatchers.any;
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
import com.terrafortuna.wealthcore.spclient.AccountInfo;
import com.terrafortuna.wealthcore.spclient.ClientSpClient;
import com.terrafortuna.wealthcore.spclient.OpenAccountRequest;
import com.terrafortuna.wealthcore.spclient.OpenAccountResult;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(CliController.class)
class CliControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    ClientSpClient sp;

    @Test
    void openAccountReturns201WithDigit() throws Exception {
        when(sp.openAccount(anyString(), any(OpenAccountRequest.class))).thenReturn(new OpenAccountResult(
                "AC50000001", "3", "OPEN", new SpResultCode("0000", "ACCOUNT AC50000001-3 OPENED STATUS OPEN")));
        mvc.perform(post("/api/cli/accounts").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"clientId\":\"CL00002201\",\"acctType\":\"CA\",\"advisorId\":\"ADV10001\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.display").value("AC50000001-3"))
                .andExpect(jsonPath("$.status").value("OPEN"));
    }

    @Test
    void gs12MarginLowNetWorthIs422() throws Exception {
        when(sp.openAccount(anyString(), any(OpenAccountRequest.class))).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1005", "CLI-BR-005 LIQUID NET WORTH BELOW 25000")));
        mvc.perform(post("/api/cli/accounts").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"clientId\":\"CL00003095\",\"acctType\":\"MG\",\"advisorId\":\"ADV10001\","
                                + "\"marginAgreementDate\":\"20260310\"}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.resultCode").value("1005"))
                .andExpect(jsonPath("$.ruleId").value("CLI-BR-005"));
    }

    @Test
    void inquiryAcceptsPrintedFormWithDigit() throws Exception {
        when(sp.account(anyString(), eq("AC00009001"), eq("9"))).thenReturn(new AccountInfo("AC00009001",
                "CL00003090", "CA", "OPEN", "9", "HIGH", "VER", List.of("RST-OFAC"), true, true,
                new SpResultCode("0000", "ACCOUNT AC00009001-9 OPEN")));
        mvc.perform(get("/api/cli/accounts/AC00009001-9"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.restrictions[0]").value("RST-OFAC"))
                .andExpect(jsonPath("$.buyBlocked").value(true))
                .andExpect(jsonPath("$.sellBlocked").value(true));
    }

    @Test
    void wrongDigitIs422() throws Exception {
        when(sp.account(anyString(), eq("AC00004417"), eq("3"))).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1001", "CLI-BR-001 VERIFICATION DIGIT MISMATCH FOR AC00004417")));
        mvc.perform(get("/api/cli/accounts/AC00004417").param("check", "3"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.ruleId").value("CLI-BR-001"));
    }

    @Test
    void unknownAccountIs404() throws Exception {
        when(sp.account(anyString(), eq("AC99999999"), isNull())).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1404", "ACCOUNT AC99999999 NOT FOUND")));
        mvc.perform(get("/api/cli/accounts/AC99999999")).andExpect(status().isNotFound());
    }
}
