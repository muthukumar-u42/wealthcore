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
import com.terrafortuna.wealthcore.spclient.TeamMaintRequest;
import com.terrafortuna.wealthcore.spclient.TeamMaintResult;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(AdvisorController.class)
class AdvisorTeamMaintControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    AdvisorSpClient sp;

    static final String BODY = "{\"action\":\"T\",\"teamId\":\"TEAM0001\",\"teamName\":\"ALPHA TEAM\",\"user\":\"ADVADM01\"}";

    @Test
    void saved() throws Exception {
        when(sp.maintainTeam(any(), any(TeamMaintRequest.class)))
                .thenReturn(new TeamMaintResult("TEAM0001", "ACTIVE",
                        new SpResultCode("0000", "TEAM TEAM0001 SAVED")));
        mvc.perform(put("/api/advisors/team-maintenance")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.resultId").value("TEAM0001"))
                .andExpect(jsonPath("$.status").value("ACTIVE"));
    }

    @Test
    void unknownOwnerIsNotFound() throws Exception {
        when(sp.maintainTeam(any(), any(TeamMaintRequest.class)))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1404", "ADVSP003 OWNER NOT FOUND")));
        mvc.perform(put("/api/advisors/team-maintenance")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.resultCode").value("1404"));
    }

    @Test
    void percentOverIsUnprocessable() throws Exception {
        when(sp.maintainTeam(any(), any(TeamMaintRequest.class)))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1009", "ADV-BR-004 TEAM PERCENT WOULD EXCEED 100")));
        mvc.perform(put("/api/advisors/team-maintenance")
                        .contentType(MediaType.APPLICATION_JSON).content(BODY))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.resultCode").value("1009"));
    }
}
