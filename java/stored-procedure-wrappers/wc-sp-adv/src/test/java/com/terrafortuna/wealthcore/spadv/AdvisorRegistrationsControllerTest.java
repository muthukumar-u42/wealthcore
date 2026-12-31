/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.UpdateRegistrationsRequest;
import com.terrafortuna.wealthcore.spclient.UpdateRegistrationsResult;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(AdvisorController.class)
class AdvisorRegistrationsControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    AdvisorSpClient sp;

    static final String BODY = "{\"registrations\":\"S65\",\"states\":\"NY NJ\",\"user\":\"ADVADM01\"}";

    @Test
    void updated() throws Exception {
        when(sp.updateRegistrations(any(), any(), any(UpdateRegistrationsRequest.class)))
                .thenReturn(new UpdateRegistrationsResult("ACTIVE", "S65", "NY NJ",
                        new SpResultCode("0000", "ADVISOR ADV10001 REGISTRATIONS UPDATED ACTIVE")));
        mvc.perform(put("/api/advisors/ADV10001/registrations")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.status").value("ACTIVE"))
                .andExpect(jsonPath("$.registrations").value("S65"));
    }

    @Test
    void unknownIsNotFound() throws Exception {
        when(sp.updateRegistrations(any(), any(), any(UpdateRegistrationsRequest.class)))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1404", "ADVSP002 ADVISOR NOT FOUND")));
        mvc.perform(put("/api/advisors/ADV19999/registrations")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.resultCode").value("1404"));
    }
}
