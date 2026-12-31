/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import com.terrafortuna.wealthcore.common.Correlation;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.CreateAdvisorRequest;
import com.terrafortuna.wealthcore.spclient.CreateAdvisorResult;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * ADV stored-procedure wrapper.
 * POST /api/advisors -> ADVSP001 create advisor: 201 with the advisor id and status ACTIVE or PENDING.
 * The X-Request-Id header is the idempotency key (WC-SP-004). 422 bad input (1001) or missing name/branch (1002).
 * 409 advisor id already exists (1007) or CRD number already used (1008).
 */
@RestController
@RequestMapping("/api/advisors")
public class AdvisorController {
    private final AdvisorSpClient sp;

    public AdvisorController(AdvisorSpClient sp) {
        this.sp = sp;
    }

    @PostMapping
    public ResponseEntity<Map<String, Object>> create(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @RequestBody CreateAdvisorRequest req) {
        CreateAdvisorResult r = sp.createAdvisor(Correlation.orNew(requestId), req);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("advisorId", r.advisorId());
        body.put("status", r.status());
        body.put("message", r.result().message());
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        HttpStatus st = switch (e.result().code()) {
            case "1007", "1008" -> HttpStatus.CONFLICT;
            default -> HttpStatus.UNPROCESSABLE_ENTITY;
        };
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("resultCode", e.result().code());
        body.put("message", e.result().message());
        return ResponseEntity.status(st).body(body);
    }
}
