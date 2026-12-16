/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcli;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AccountInfo;
import com.terrafortuna.wealthcore.spclient.BeneficiaryRequest;
import com.terrafortuna.wealthcore.spclient.BeneficiaryResult;
import com.terrafortuna.wealthcore.spclient.ClientSpClient;
import com.terrafortuna.wealthcore.spclient.ClosureResult;
import com.terrafortuna.wealthcore.spclient.CreateClientRequest;
import com.terrafortuna.wealthcore.spclient.CreateClientResult;
import com.terrafortuna.wealthcore.spclient.KycResult;
import com.terrafortuna.wealthcore.spclient.OpenAccountRequest;
import com.terrafortuna.wealthcore.spclient.OpenAccountResult;
import com.terrafortuna.wealthcore.spclient.ProfileResult;
import com.terrafortuna.wealthcore.spclient.ProfileUpdateRequest;
import com.terrafortuna.wealthcore.spclient.RestrictionResult;
import com.terrafortuna.wealthcore.spclient.SsiRequest;
import com.terrafortuna.wealthcore.spclient.SsiResult;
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

    @Test
    void addRestrictionCreated() throws Exception {
        when(sp.restriction(anyString(), eq("AC00006120"), eq("A"), eq("RST-LEGL"), eq("COURT ORDER 77"),
                isNull(), eq("CSV01"))).thenReturn(new RestrictionResult("AC00006120", "AC00006120RST-LEGL",
                        "RST-LEGL", new SpResultCode("0000", "RST-LEGL ADDED")));
        mvc.perform(post("/api/cli/accounts/AC00006120/restrictions").contentType(MediaType.APPLICATION_JSON)
                .content("{\"code\":\"RST-LEGL\",\"reason\":\"COURT ORDER 77\",\"user\":\"CSV01\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.restrictionId").value("AC00006120RST-LEGL"))
                .andExpect(jsonPath("$.activeRestrictions[0]").value("RST-LEGL"));
    }

    @Test
    void addDuplicateIsConflictAndSystemCodeIs422() throws Exception {
        when(sp.restriction(anyString(), anyString(), eq("A"), eq("RST-LEGL"), anyString(), isNull(), anyString()))
                .thenThrow(new WcException.BusinessRule(new SpResultCode("1409", "RST-LEGL IS ALREADY ACTIVE")));
        when(sp.restriction(anyString(), anyString(), eq("A"), eq("RST-90D"), anyString(), isNull(), anyString()))
                .thenThrow(new WcException.BusinessRule(new SpResultCode("1030", "CLI-BR-030 RST-90D IS SET BY RSK")));
        mvc.perform(post("/api/cli/accounts/AC00006120/restrictions").contentType(MediaType.APPLICATION_JSON)
                .content("{\"code\":\"RST-LEGL\",\"reason\":\"X\",\"user\":\"CSV01\"}"))
                .andExpect(status().isConflict());
        mvc.perform(post("/api/cli/accounts/AC00006120/restrictions").contentType(MediaType.APPLICATION_JSON)
                .content("{\"code\":\"RST-90D\",\"reason\":\"X\",\"user\":\"CSV01\"}"))
                .andExpect(status().isUnprocessableEntity());
    }

    @Test
    void removeRestriction() throws Exception {
        when(sp.restriction(anyString(), eq("AC00006120"), eq("R"), eq("RST-LEGL"), isNull(), isNull(), eq("CSV02")))
                .thenReturn(new RestrictionResult("AC00006120", "AC00006120RST-LEGL", "",
                        new SpResultCode("0000", "RST-LEGL LIFTED")));
        when(sp.restriction(anyString(), eq("AC00006120"), eq("R"), eq("RST-FRZE"), isNull(), isNull(), eq("CSV02")))
                .thenThrow(new WcException.BusinessRule(new SpResultCode("1404", "RST-FRZE IS NOT ACTIVE")));
        mvc.perform(delete("/api/cli/accounts/AC00006120/restrictions/RST-LEGL").param("user", "CSV02"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.activeRestrictions").isEmpty());
        mvc.perform(delete("/api/cli/accounts/AC00006120/restrictions/RST-FRZE").param("user", "CSV02"))
                .andExpect(status().isNotFound());
    }

    @Test
    void closureStartAndFinal() throws Exception {
        when(sp.closure(anyString(), eq("AC50000038"), eq(false), eq(false), eq("CSV01"))).thenReturn(
                new ClosureResult("AC50000038", "CLOSING", new SpResultCode("0000", "OPEN -> CLOSING")));
        when(sp.closure(anyString(), eq("AC50000038"), eq(true), eq(true), eq("CSV02"))).thenReturn(
                new ClosureResult("AC50000038", "CLOSED", new SpResultCode("0000", "CLOSING -> CLOSED")));
        mvc.perform(post("/api/cli/accounts/AC50000038/closure").contentType(MediaType.APPLICATION_JSON)
                .content("{\"finalCheckIssued\":false,\"user\":\"CSV01\"}"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CLOSING"));
        mvc.perform(post("/api/cli/accounts/AC50000038/closure/final").contentType(MediaType.APPLICATION_JSON)
                .content("{\"finalCheckIssued\":true,\"user\":\"CSV02\"}"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CLOSED"));
    }

    @Test
    void closureBlockedIsConflict() throws Exception {
        when(sp.closure(anyString(), eq("AC00004417"), eq(false), eq(false), anyString()))
                .thenThrow(new WcException.BusinessRule(new SpResultCode("1409",
                        "CLI-BR-031 AC00004417 CANNOT START CLOSING: CASH(60000.00) ORDERS(50)")));
        mvc.perform(post("/api/cli/accounts/AC00004417/closure").contentType(MediaType.APPLICATION_JSON)
                .content("{\"finalCheckIssued\":false,\"user\":\"CSV01\"}"))
                .andExpect(status().isConflict());
    }

    @Test
    void updateProfileReturnsProfileAfterSave() throws Exception {
        when(sp.updateProfile(anyString(), eq("CL00003002"), any(ProfileUpdateRequest.class))).thenReturn(
                new ProfileResult("CL00003002", "BALANCED", "4", "08", "MED", "150000.50", "2026-12-16", "0001",
                        "5", new SpResultCode("0000", "SAVED 5 CHANGE(S), PROFILE APPLIED TO 1 ACCOUNT(S)")));
        mvc.perform(put("/api/cli/clients/CL00003002/profile").contentType(MediaType.APPLICATION_JSON)
                .content("{\"objective\":\"BALANCED\",\"riskTolerance\":\"4\",\"timeHorizon\":\"8\","
                        + "\"liquidityNeed\":\"MED\",\"liquidNetWorth\":\"150000.50\",\"user\":\"CSV01\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.objective").value("BALANCED"))
                .andExpect(jsonPath("$.liquidNetWorth").value("150000.50"))
                .andExpect(jsonPath("$.accountsUpdated").value(1))
                .andExpect(jsonPath("$.changes").value(5));
    }

    @Test
    void updateProfileErrors() throws Exception {
        when(sp.updateProfile(anyString(), eq("CL99999999"), any(ProfileUpdateRequest.class))).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1404", "CLISP003 CLIENT CL99999999 NOT FOUND")));
        when(sp.updateProfile(anyString(), eq("CL00003020"), any(ProfileUpdateRequest.class))).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1005",
                        "CLI-BR-005 MARGIN ACCOUNT: RISK TOLERANCE 2 BELOW 3")));
        mvc.perform(put("/api/cli/clients/CL99999999/profile").contentType(MediaType.APPLICATION_JSON)
                .content("{\"objective\":\"GROWTH\",\"user\":\"CSV01\"}"))
                .andExpect(status().isNotFound());
        mvc.perform(put("/api/cli/clients/CL00003020/profile").contentType(MediaType.APPLICATION_JSON)
                .content("{\"riskTolerance\":\"2\",\"user\":\"CSV01\"}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.ruleId").value("CLI-BR-005"));
    }

    @Test
    void addSsiCreated() throws Exception {
        when(sp.addSsi(anyString(), any(SsiRequest.class))).thenReturn(new SsiResult("SIA00004417E", "",
                "AC00004417", "CL00002201", new SpResultCode("0000", "SSI SIA00004417E ADDED (EQ DTC)")));
        mvc.perform(post("/api/cli/ssis").contentType(MediaType.APPLICATION_JSON)
                .content("{\"scope\":\"A\",\"accountNo\":\"AC00004417\",\"assetClass\":\"EQ\","
                        + "\"method\":\"DTC\",\"dtcParticipant\":\"0947\",\"agentId\":\"021000021\","
                        + "\"agentAccount\":\"12345678\",\"beneficiary\":\"SYNTH\",\"maker\":\"OPSANL01\","
                        + "\"checker\":\"OPSSUP01\",\"callback\":\"Y\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.ssiId").value("SIA00004417E"))
                .andExpect(jsonPath("$.clientId").value("CL00002201"));
    }

    @Test
    void addSsiMakerEqualsCheckerIs422() throws Exception {
        when(sp.addSsi(anyString(), any(SsiRequest.class))).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1030", "CLISP004 MAKER AND CHECKER MUST DIFFER (OPSANL01)")));
        mvc.perform(post("/api/cli/ssis").contentType(MediaType.APPLICATION_JSON)
                .content("{\"scope\":\"A\",\"accountNo\":\"AC00004417\",\"maker\":\"OPSANL01\","
                        + "\"checker\":\"OPSANL01\",\"callback\":\"Y\"}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.resultCode").value("1030"));
    }

    @Test
    void recordKycReviewCreated() throws Exception {
        when(sp.recordKyc(anyString(), eq("CL00003090"), eq("KR"), isNull(), eq("CMPAML01"), isNull())).thenReturn(
                new KycResult("CL00003090", "VER", "2027-12-16", "K526121612105426", "0000", "0000",
                        new SpResultCode("0000", "CLI-BR-023 KYC REVIEW COMPLETED")));
        mvc.perform(post("/api/cli/clients/CL00003090/kyc-results").contentType(MediaType.APPLICATION_JSON)
                .content("{\"resultType\":\"KR\",\"approver\":\"CMPAML01\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.nextReview").value("2027-12-16"))
                .andExpect(jsonPath("$.cipStatus").value("VER"));
    }

    @Test
    void recordKycCipNotAwaitingIs422() throws Exception {
        when(sp.recordKyc(anyString(), eq("CL00003001"), eq("CV"), isNull(), eq("CMPAML01"), isNull())).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1020", "CLI-BR-020 CIP NOT AWAITING DOCUMENTS")));
        mvc.perform(post("/api/cli/clients/CL00003001/kyc-results").contentType(MediaType.APPLICATION_JSON)
                .content("{\"resultType\":\"CV\",\"approver\":\"CMPAML01\"}"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.resultCode").value("1020"));
    }

    @Test
    void beneficiaryAddReturnsTotals() throws Exception {
        when(sp.beneficiary(anyString(), eq("AC00004417"), any(BeneficiaryRequest.class))).thenReturn(
                new BeneficiaryResult("AC00004417", "AC00004417B01", "0001", "60.00", "0.00",
                        new SpResultCode("0000", "BENEFICIARY AC00004417B01 ADDED (P 60.00%)")));
        mvc.perform(post("/api/cli/accounts/AC00004417/beneficiaries").contentType(MediaType.APPLICATION_JSON)
                .content("{\"action\":\"A\",\"tier\":\"P\",\"name\":\"SYNTH SPOUSE\","
                        + "\"relation\":\"SPOUSE\",\"share\":\"60\",\"user\":\"CSV01\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.beneficiaryId").value("AC00004417B01"))
                .andExpect(jsonPath("$.primaryTotal").value("60.00"))
                .andExpect(jsonPath("$.activeCount").value(1));
    }

    @Test
    void beneficiaryTierOver100IsConflict() throws Exception {
        when(sp.beneficiary(anyString(), eq("AC00004417"), any(BeneficiaryRequest.class))).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1409",
                        "CLISP008 TIER P TOTAL 100.00 + 1.00 EXCEEDS 100.00")));
        mvc.perform(post("/api/cli/accounts/AC00004417/beneficiaries").contentType(MediaType.APPLICATION_JSON)
                .content("{\"action\":\"A\",\"tier\":\"P\",\"name\":\"X\",\"relation\":\"OTHER\","
                        + "\"share\":\"1\",\"user\":\"CSV01\"}"))
                .andExpect(status().isConflict());
    }

    @Test
    void createClientCreated() throws Exception {
        when(sp.createClient(anyString(), any(CreateClientRequest.class))).thenReturn(new CreateClientResult(
                "CL50000020", "ACTIVE", "PEND", new SpResultCode("0000", "CLIENT CL50000020 CREATED, CIP PENDING")));
        mvc.perform(post("/api/cli/clients").contentType(MediaType.APPLICATION_JSON)
                .content("{\"clientType\":\"IND\",\"lastName\":\"TESTER\",\"firstName\":\"SAM\","
                        + "\"dob\":\"19900115\",\"taxIdHash\":\"HT0000000000T001\",\"user\":\"ONB01\"}"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.clientId").value("CL50000020"))
                .andExpect(jsonPath("$.cipStatus").value("PEND"));
    }

    @Test
    void createClientDuplicateIsConflictWithExistingId() throws Exception {
        when(sp.createClient(anyString(), any(CreateClientRequest.class))).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1007", "CLI-BR-007 DUPLICATE CLIENT - EXISTING CL00002201")));
        mvc.perform(post("/api/cli/clients").contentType(MediaType.APPLICATION_JSON)
                .content("{\"clientType\":\"IND\",\"lastName\":\"WHITFIELD\",\"user\":\"ONB01\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.existingClientId").value("CL00002201"))
                .andExpect(jsonPath("$.ruleId").value("CLI-BR-007"));
    }
}
