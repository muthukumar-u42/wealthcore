/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spref;

import com.terrafortuna.wealthcore.common.Correlation;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.CusipCheck;
import com.terrafortuna.wealthcore.spclient.RefSpClient;
import com.terrafortuna.wealthcore.spclient.RefSpClient.KeyType;
import com.terrafortuna.wealthcore.spclient.SecurityInfo;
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

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        HttpStatus st = switch (e.result().code()) {
            case "1404" -> HttpStatus.NOT_FOUND;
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
