/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.CreateAdvisorRequest;
import com.terrafortuna.wealthcore.spclient.CreateAdvisorResult;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(AdvisorController.class)
class AdvisorControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    AdvisorSpClient sp;

    static final String BODY = "{\"name\":\"ADVISOR CHARLIE (SYNTHETIC)\",\"branch\":\"BR0101\","
            + "\"registrations\":\"S7 S66\",\"states\":\"NY\",\"user\":\"ADVADM01\"}";

    @Test
    void created() throws Exception {
        when(sp.createAdvisor(any(), any(CreateAdvisorRequest.class)))
                .thenReturn(new CreateAdvisorResult("ADV10003", "ACTIVE",
                        new SpResultCode("0000", "ADVISOR ADV10003 CREATED ACTIVE")));
        mvc.perform(post("/api/advisors").header("X-WC-Request-Id", "req-1")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.advisorId").value("ADV10003"))
                .andExpect(jsonPath("$.status").value("ACTIVE"));
    }

    @Test
    void duplicateIsConflict() throws Exception {
        when(sp.createAdvisor(any(), any(CreateAdvisorRequest.class)))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1007", "ADVSP001 ADVISOR ADV10001 ALREADY EXISTS")));
        mvc.perform(post("/api/advisors").contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.resultCode").value("1007"));
    }

    @Test
    void missingNameIsUnprocessable() throws Exception {
        when(sp.createAdvisor(any(), any(CreateAdvisorRequest.class)))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1002", "ADVSP001 NAME REQUIRED")));
        mvc.perform(post("/api/advisors").contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.resultCode").value("1002"));
    }
}
