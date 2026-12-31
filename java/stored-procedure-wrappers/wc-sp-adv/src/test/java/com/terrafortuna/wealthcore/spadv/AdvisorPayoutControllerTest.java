/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.PayoutStatementResult;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(AdvisorController.class)
class AdvisorPayoutControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    AdvisorSpClient sp;

    @Test
    void found() throws Exception {
        when(sp.payoutStatement(any(), any()))
                .thenReturn(new PayoutStatementResult("127.72", "127.72", "30.65", "0.00", "0.00", "30.65",
                        new SpResultCode("0000", "PAYOUT STATEMENT ADV10001 202603 FOUND")));
        mvc.perform(get("/api/advisors/ADV10001/payouts/202603"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.net").value("30.65"))
                .andExpect(jsonPath("$.payout").value("30.65"));
    }

    @Test
    void missingIsNotFound() throws Exception {
        when(sp.payoutStatement(any(), any()))
                .thenThrow(new WcException.BusinessRule(
                        new SpResultCode("1404", "ADVSP006 PAYOUT STATEMENT NOT FOUND")));
        mvc.perform(get("/api/advisors/ADV10001/payouts/202602"))
                .andExpect(status().isNotFound())
                .andExpect(jsonPath("$.resultCode").value("1404"));
    }
}
