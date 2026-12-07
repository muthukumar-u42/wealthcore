/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spref;

import com.terrafortuna.wealthcore.common.Correlation;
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
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * REF stored-procedure wrapper.
 * <ul>
 *   <li>GET /api/ref/securities/{id}[?by=id|cusip|symbol] -> REFSP011 (a symbol resolves to the active security,
 *       REF-BR-003; tradable only when ACTIVE, REF-BR-004).</li>
 *   <li>GET /api/ref/cusip/{cusip}/validation -> REFSP015: 200 valid, 422 check-digit mismatch (REF-BR-001)
 *       with the expected digit, 200 with the computed digit for an 8-character base.</li>
 *   <li>GET /api/ref/calendars/{cal}/add?date=yyyyMMdd&amp;days=n -> REFSP010 ADD (REF-BR-010; a non-business date
 *       is rolled first, REF-BR-011), GET /api/ref/calendars/{cal}/count?from=&amp;to= -> CNT (business days after
 *       from up to to), GET /api/ref/calendars/{cal}/days/{date} -> INFO (business day, month end, early close,
 *       holiday). 400 bad input (1001), 404 outside the loaded calendar (REF-BR-013).</li>
 *   <li>GET /api/ref/securities/{id}/price[?asOf=yyyyMMdd] -> REFSP012: price as of the date with its basis
 *       (AS-OF / CARRIED-FWD / PRIOR-USABLE), stale flag and age (REF-BR-020/021/023); 404 no usable price.</li>
 *   <li>GET /api/ref/bonds/{id}/accrued?settle=yyyyMMdd&amp;face=n -> REFSP013: accrued interest rounded once to
 *       the cent with days, accrual start and odd first period (REF-BR-030..035); 400 bad input, 404 no terms.</li>
 *   <li>GET /api/ref/params/{id}[?asOf=yyyyMMdd] -> REFSP014: the value effective on the date with its range
 *       (REF-BR-040); 404 unknown or not effective (1404), 409 overlapping ranges (1409).</li>
 * </ul>
 * 404 unknown security (1404), 400 bad lookup key or characters (1001 on lookup, 1012), 503 technical.
 */
@RestController
@RequestMapping("/api/ref")
public class RefController {
    private final RefSpClient sp;

    public RefController(RefSpClient sp) {
        this.sp = sp;
    }

    @GetMapping("/securities/{id}")
    public ResponseEntity<Map<String, Object>> security(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String id, @RequestParam(defaultValue = "id") String by) {
        KeyType type = switch (by.toLowerCase()) {
            case "cusip" -> KeyType.CUSIP;
            case "symbol" -> KeyType.SYMBOL;
            case "id" -> KeyType.SECURITY_ID;
            default -> null;
        };
        if (type == null) {
            return ResponseEntity.badRequest().body(Map.of("resultCode", "1001", "ruleId", "REF-BR-003",
                    "message", "by must be id, cusip or symbol"));
        }
        SecurityInfo s = sp.lookup(Correlation.orNew(requestId), type, id);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("securityId", s.securityId());
        body.put("cusip", s.cusip());
        body.put("isin", s.isin());
        body.put("symbol", s.symbol());
        body.put("description", s.description());
        body.put("assetClass", s.assetClass());
        body.put("status", s.status());
        body.put("riskClass", s.riskClass());
        body.put("marginable", s.marginable());
        body.put("tradable", s.tradable());
        return ResponseEntity.ok(body);
    }

    @GetMapping("/cusip/{cusip}/validation")
    public ResponseEntity<Map<String, Object>> cusip(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String cusip) {
        CusipCheck c = sp.validateCusip(Correlation.orNew(requestId), cusip);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("input", c.input());
        body.put("checkDigit", c.checkDigit());
        body.put("valid", c.valid());
        body.put("cusip", c.cusip());
        body.put("isin", c.isin());
        body.put("resultCode", c.result().code());
        body.put("message", c.result().message());
        HttpStatus st = "1001".equals(c.result().code()) ? HttpStatus.UNPROCESSABLE_ENTITY : HttpStatus.OK;
        return ResponseEntity.status(st).body(body);
    }

    @GetMapping("/calendars/{cal}/add")
    public Map<String, Object> addBusinessDays(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String cal, @RequestParam String date, @RequestParam int days) {
        return dayBody(sp.businessDays(Correlation.orNew(requestId), DayFunction.ADD, cal, date, "", days));
    }

    @GetMapping("/calendars/{cal}/count")
    public Map<String, Object> countBusinessDays(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String cal, @RequestParam String from, @RequestParam String to) {
        return dayBody(sp.businessDays(Correlation.orNew(requestId), DayFunction.COUNT, cal, from, to, 0));
    }

    @GetMapping("/calendars/{cal}/days/{date}")
    public Map<String, Object> dayInfo(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String cal, @PathVariable String date) {
        return dayBody(sp.businessDays(Correlation.orNew(requestId), DayFunction.INFO, cal, date, "", 0));
    }

    @GetMapping("/securities/{id}/price")
    public Map<String, Object> price(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String id, @RequestParam(defaultValue = "") String asOf) {
        PriceAsOf p = sp.priceAsOf(Correlation.orNew(requestId), id, asOf);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("securityId", p.securityId());
        body.put("price", p.price());
        body.put("priceDate", p.priceDate());
        body.put("source", p.source());
        body.put("sourceRank", p.sourceRank());
        body.put("status", p.status());
        body.put("basis", p.basis());
        body.put("staleFlag", p.staleFlag());
        body.put("daysOld", p.daysOld());
        body.put("pendingReview", p.pendingReview());
        body.put("message", p.result().message());
        return body;
    }

    @GetMapping("/bonds/{id}/accrued")
    public Map<String, Object> accrued(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String id, @RequestParam String settle, @RequestParam BigDecimal face) {
        AccruedInterest a = sp.accruedInterest(Correlation.orNew(requestId), id, settle, face);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("securityId", a.securityId());
        body.put("settleDate", a.settleDate());
        body.put("face", a.face());
        body.put("accrued", a.accrued());
        body.put("days", a.days());
        body.put("periodDays", a.periodDays());
        body.put("accrualStart", a.accrualStart());
        body.put("nextCoupon", a.nextCoupon());
        body.put("convention", a.convention());
        body.put("oddPeriod", a.oddPeriod());
        body.put("message", a.result().message());
        return body;
    }

    @GetMapping("/params/{id}")
    public Map<String, Object> parameter(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String id, @RequestParam(defaultValue = "") String asOf) {
        ParamValue v = sp.parameter(Correlation.orNew(requestId), id, asOf);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("paramId", v.paramId());
        body.put("value", v.value());
        body.put("effFrom", v.effFrom());
        body.put("effTo", v.effTo());
        body.put("approvedBy", v.approvedBy());
        body.put("description", v.description());
        body.put("message", v.result().message());
        return body;
    }

    private static Map<String, Object> dayBody(BusinessDayCalc d) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("date", d.date());
        body.put("count", d.count());
        body.put("businessDay", d.businessDay());
        body.put("monthEnd", d.monthEnd());
        body.put("earlyClose", d.earlyClose());
        body.put("holiday", d.holiday());
        body.put("message", d.result().message());
        return body;
    }

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        HttpStatus st = switch (e.result().code()) {
            case "1404" -> HttpStatus.NOT_FOUND;
            case "1409" -> HttpStatus.CONFLICT;
            case "1001", "1012" -> HttpStatus.BAD_REQUEST;
            default -> HttpStatus.UNPROCESSABLE_ENTITY;
        };
        return ResponseEntity.status(st).body(Map.of(
                "resultCode", e.result().code(), "ruleId", e.ruleId(), "message", e.result().message()));
    }

    @ExceptionHandler(WcException.Technical.class)
    ResponseEntity<Map<String, Object>> technical(WcException.Technical e) {
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of(
                "resultCode", e.result().code(), "message", e.result().message()));
    }
}
