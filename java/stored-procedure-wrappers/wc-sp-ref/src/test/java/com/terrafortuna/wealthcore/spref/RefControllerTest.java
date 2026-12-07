/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spref;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.terrafortuna.wealthcore.common.SpResultCode;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AccruedInterest;
import com.terrafortuna.wealthcore.spclient.BusinessDayCalc;
import com.terrafortuna.wealthcore.spclient.CusipCheck;
import com.terrafortuna.wealthcore.spclient.ParamValue;
import com.terrafortuna.wealthcore.spclient.PriceAsOf;
import com.terrafortuna.wealthcore.spclient.RefSpClient;
import com.terrafortuna.wealthcore.spclient.RefSpClient.DayFunction;
import com.terrafortuna.wealthcore.spclient.RefSpClient.KeyType;
import com.terrafortuna.wealthcore.spclient.SecurityInfo;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(RefController.class)
class RefControllerTest {
    @Autowired
    MockMvc mvc;
    @MockBean
    RefSpClient sp;

    @Test
    void symbolLookupReturnsTradableSecurity() throws Exception {
        when(sp.lookup(anyString(), eq(KeyType.SYMBOL), eq("TFAC"))).thenReturn(new SecurityInfo("TFAC",
                "99Z1TF107", "US99Z1TF1078", "TFAC", "TERRAFORTUNA ACME CORP COM (SYNTHETIC)", "EQ", "ACTIVE", 3,
                true, true, new SpResultCode("0000", "SECURITY TFAC ACTIVE")));
        mvc.perform(get("/api/ref/securities/TFAC").param("by", "symbol"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.cusip").value("99Z1TF107"))
                .andExpect(jsonPath("$.tradable").value(true))
                .andExpect(jsonPath("$.riskClass").value(3));
    }

    @Test
    void unknownSecurityIs404() throws Exception {
        when(sp.lookup(anyString(), eq(KeyType.SECURITY_ID), eq("NOPE"))).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1404", "SECURITY NOPE NOT FOUND")));
        mvc.perform(get("/api/ref/securities/NOPE")).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.resultCode").value("1404"));
    }

    @Test
    void badLookupKeyIs400() throws Exception {
        mvc.perform(get("/api/ref/securities/TFAC").param("by", "isin")).andExpect(status().isBadRequest());
    }

    @Test
    void cusipMismatchIs422WithExpectedDigit() throws Exception {
        when(sp.validateCusip(anyString(), eq("99Z9NW107"))).thenReturn(new CusipCheck("99Z9NW107", "9", false,
                "99Z9NW109", "US99Z9NW1091",
                new SpResultCode("1001", "REF-BR-001 CHECK DIGIT MISMATCH: EXPECTED 9")));
        mvc.perform(get("/api/ref/cusip/99Z9NW107/validation"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.checkDigit").value("9"))
                .andExpect(jsonPath("$.valid").value(false));
    }

    @Test
    void validCusipIs200WithIsin() throws Exception {
        when(sp.validateCusip(anyString(), eq("99Z1TF107"))).thenReturn(new CusipCheck("99Z1TF107", "7", true,
                "99Z1TF107", "US99Z1TF1078", new SpResultCode("0000", "CUSIP 99Z1TF107 VALID")));
        mvc.perform(get("/api/ref/cusip/99Z1TF107/validation"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.isin").value("US99Z1TF1078"));
    }

    @Test
    void addBusinessDaysRollsGoodFriday() throws Exception {
        when(sp.businessDays(anyString(), eq(DayFunction.ADD), eq("NYSE"), eq("20260403"), eq(""), eq(0)))
                .thenReturn(new BusinessDayCalc("20260406", 0, true, false, false, "GOOD FRIDAY",
                        new SpResultCode("0000", "NYSE 20260403 0 BUSINESS DAYS = 20260406")));
        mvc.perform(get("/api/ref/calendars/NYSE/add").param("date", "20260403").param("days", "0"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.date").value("20260406"))
                .andExpect(jsonPath("$.holiday").value("GOOD FRIDAY"));
    }

    @Test
    void dateOutsideCalendarIs404() throws Exception {
        when(sp.businessDays(anyString(), eq(DayFunction.INFO), eq("NYSE"), eq("20301231"), eq(""), eq(0)))
                .thenThrow(new WcException.BusinessRule(new SpResultCode("1404",
                        "REF-BR-013 NYSE 20301231 IS OUTSIDE THE LOADED CALENDAR")));
        mvc.perform(get("/api/ref/calendars/NYSE/days/20301231")).andExpect(status().isNotFound())
                .andExpect(jsonPath("$.resultCode").value("1404"));
    }

    @Test
    void parameterValueWithRange() throws Exception {
        when(sp.parameter(anyString(), eq("SEC31_RATE"), eq("20240101"))).thenReturn(new ParamValue("SEC31_RATE",
                "20240101", new BigDecimal("8.00000000"), "20230227", "20240521", "REFSUP01",
                "SEC SECTION 31 FEE USD PER MILLION", new SpResultCode("0000", "SEC31_RATE = 8.00000000")));
        mvc.perform(get("/api/ref/params/SEC31_RATE").param("asOf", "20240101"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.value").value(8.0))
                .andExpect(jsonPath("$.effTo").value("20240521"));
    }

    @Test
    void overlappingRangesIs409() throws Exception {
        when(sp.parameter(anyString(), eq("BAD"), eq(""))).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1409", "REF-BR-040 BAD HAS OVERLAPPING RANGES ON 20261208")));
        mvc.perform(get("/api/ref/params/BAD")).andExpect(status().isConflict())
                .andExpect(jsonPath("$.resultCode").value("1409"));
    }

    @Test
    void priceAsOfCarriesBasisAndStaleFlag() throws Exception {
        when(sp.priceAsOf(anyString(), eq("BLPK"), eq("20250605"))).thenReturn(new PriceAsOf("BLPK", "20250605",
                new BigDecimal("101.250000"), "20250603", "CONS", 2, "VALID", "PRIOR-USABLE", "ST", 2, true,
                new SpResultCode("0000", "BLPK 101.250000 ON 20250603 PRIOR-USABLE (2 BUS DAYS OLD)")));
        mvc.perform(get("/api/ref/securities/BLPK/price").param("asOf", "20250605"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.price").value(101.25))
                .andExpect(jsonPath("$.basis").value("PRIOR-USABLE"))
                .andExpect(jsonPath("$.staleFlag").value("ST"))
                .andExpect(jsonPath("$.daysOld").value(2))
                .andExpect(jsonPath("$.pendingReview").value(true));
    }

    @Test
    void noUsablePriceIs404() throws Exception {
        when(sp.priceAsOf(anyString(), eq("BLPK"), eq("20200101"))).thenThrow(new WcException.BusinessRule(
                new SpResultCode("1404", "REF-BR-020 NO PRICE FOR BLPK ON OR BEFORE 20200101")));
        mvc.perform(get("/api/ref/securities/BLPK/price").param("asOf", "20200101"))
                .andExpect(status().isNotFound()).andExpect(jsonPath("$.resultCode").value("1404"));
    }

    @Test
    void accruedInterestForCorporateBond() throws Exception {
        when(sp.accruedInterest(anyString(), eq("NWND31"), eq("20260317"), any(BigDecimal.class))).thenReturn(
                new AccruedInterest("NWND31", "20260317", new BigDecimal("100000"), new BigDecimal("1341.67"), 92, 180,
                        "20251215", "20260615", "3036", "",
                        new SpResultCode("0000", "NWND31 AI 1341.67 3036 92 DAYS FROM 20251215 TO 20260317")));
        mvc.perform(get("/api/ref/bonds/NWND31/accrued").param("settle", "20260317").param("face", "100000"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.accrued").value(1341.67))
                .andExpect(jsonPath("$.days").value(92))
                .andExpect(jsonPath("$.accrualStart").value("20251215"));
    }

    @Test
    void settlementAfterMaturityIs400() throws Exception {
        when(sp.accruedInterest(anyString(), eq("NWND31"), eq("20310615"), any(BigDecimal.class))).thenThrow(
                new WcException.BusinessRule(new SpResultCode("1001",
                        "SETTLEMENT 20310615 IS ON OR AFTER MATURITY 20310615")));
        mvc.perform(get("/api/ref/bonds/NWND31/accrued").param("settle", "20310615").param("face", "1000"))
                .andExpect(status().isBadRequest()).andExpect(jsonPath("$.resultCode").value("1001"));
    }
}
