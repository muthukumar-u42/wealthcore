/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorActiveResult;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(AdvisorController.class)
class AdvisorActiveControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    AdvisorSpClient sp;

    @Test
    void active() throws Exception {
        when(sp.checkActive(any(), any(), any()))
                .thenReturn(new AdvisorActiveResult("ACTIVE", "S7 S66", "NY NJ", "Y",
                        new SpResultCode("0000", "ADVISOR ADV10001 ACTIVE")));
        mvc.perform(get("/api/advisors/ADV10001/active").param("business", "A").param("state", "NY"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.active").value("Y"))
                .andExpect(jsonPath("$.status").value("ACTIVE"));
    }

    @Test
    void unknownIsNotFound() throws Exception {
        when(sp.checkActive(any(), any(), any()))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1404", "ADVSP005 ADVISOR NOT FOUND")));
        mvc.perform(get("/api/advisors/ADV19999/active"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.resultCode").value("1404"));
    }

    @Test
    void notActiveIsUnprocessable() throws Exception {
        when(sp.checkActive(any(), any(), any()))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1006", "ADV-BR-001 NO STATE LICENCE FOR STATE")));
        mvc.perform(get("/api/advisors/ADV10001/active").param("state", "CA"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.resultCode").value("1006"));
    }
}
