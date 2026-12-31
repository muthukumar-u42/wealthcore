/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.SplitAgreementRequest;
import com.terrafortuna.wealthcore.spclient.SplitAgreementResult;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(AdvisorController.class)
class AdvisorSplitControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    AdvisorSpClient sp;

    static final String BODY = "{\"agreementId\":\"SPL-T001\",\"repCode\":\"R9000101\",\"effFrom\":\"20260410\","
            + "\"businessDate\":\"20260402\",\"legs\":\"ADV10001:P:60;ADV10002:S:40\","
            + "\"approved\":\"ADV10001 ADV10002\",\"branchMgr\":\"Y\",\"user\":\"ADVADM01\"}";

    @Test
    void submitted() throws Exception {
        when(sp.submitSplit(any(), any(SplitAgreementRequest.class)))
                .thenReturn(new SplitAgreementResult("SPL-T001", "ACTIVE",
                        new SpResultCode("0000", "SPLIT SPL-T001 SUBMITTED")));
        mvc.perform(post("/api/advisors/split-agreements")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.agreementId").value("SPL-T001"))
                .andExpect(jsonPath("$.status").value("ACTIVE"));
    }

    @Test
    void duplicateIsConflict() throws Exception {
        when(sp.submitSplit(any(), any(SplitAgreementRequest.class)))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1007", "ADVSP004 AGREEMENT ID ALREADY EXISTS")));
        mvc.perform(post("/api/advisors/split-agreements")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.resultCode").value("1007"));
    }

    @Test
    void missingApprovalIsUnprocessable() throws Exception {
        when(sp.submitSplit(any(), any(SplitAgreementRequest.class)))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1032", "ADV-BR-002 EVERY LEG ADVISOR MUST APPROVE")));
        mvc.perform(post("/api/advisors/split-agreements")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.resultCode").value("1032"));
    }
}
