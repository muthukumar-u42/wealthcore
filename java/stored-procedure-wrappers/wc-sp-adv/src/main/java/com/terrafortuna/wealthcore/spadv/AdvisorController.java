/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spadv;

import com.terrafortuna.wealthcore.common.Correlation;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AdvisorActiveResult;
import com.terrafortuna.wealthcore.spclient.AdvisorSpClient;
import com.terrafortuna.wealthcore.spclient.PayoutStatementResult;
import com.terrafortuna.wealthcore.spclient.CreateAdvisorRequest;
import com.terrafortuna.wealthcore.spclient.CreateAdvisorResult;
import com.terrafortuna.wealthcore.spclient.SplitAgreementRequest;
import com.terrafortuna.wealthcore.spclient.SplitAgreementResult;
import com.terrafortuna.wealthcore.spclient.TeamMaintRequest;
import com.terrafortuna.wealthcore.spclient.TeamMaintResult;
import com.terrafortuna.wealthcore.spclient.UpdateRegistrationsRequest;
import com.terrafortuna.wealthcore.spclient.UpdateRegistrationsResult;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * ADV stored-procedure wrapper.
 * POST /api/advisors -> ADVSP001 create advisor: 201 with the advisor id and status ACTIVE or PENDING.
 * The X-Request-Id header is the idempotency key (WC-SP-004). 422 bad input (1001) or missing name/branch (1002).
 * 409 advisor id already exists (1007) or CRD number already used (1008).
 * PUT /api/advisors/{advisorId}/registrations -> ADVSP002: 200 with status, registrations and states.
 * 404 unknown advisor (1404); 409 terminated (1031); 422 bad input (1001).
 * PUT /api/advisors/team-maintenance -> ADVSP003 team and rep code maintenance.
 * action R rep code, T team, M member. 200 saved, 404 unknown owner/team/advisor (1404),
 * 422 bad input (1001) or team percent over 100 (1009).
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


    @PutMapping("/{advisorId}/registrations")
    public ResponseEntity<Map<String, Object>> updateRegistrations(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String advisorId,
            @RequestBody UpdateRegistrationsRequest req) {
        UpdateRegistrationsResult r = sp.updateRegistrations(Correlation.orNew(requestId), advisorId, req);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("advisorId", advisorId);
        body.put("status", r.status());
        body.put("registrations", r.registrations());
        body.put("states", r.states());
        body.put("message", r.result().message());
        return ResponseEntity.ok(body);
    }


    @PutMapping("/team-maintenance")
    public ResponseEntity<Map<String, Object>> maintainTeam(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @RequestBody TeamMaintRequest req) {
        TeamMaintResult r = sp.maintainTeam(Correlation.orNew(requestId), req);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("resultId", r.resultId());
        body.put("status", r.status());
        body.put("message", r.result().message());
        return ResponseEntity.ok(body);
    }


    @PostMapping("/split-agreements")
    public ResponseEntity<Map<String, Object>> submitSplit(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @RequestBody SplitAgreementRequest req) {
        SplitAgreementResult r = sp.submitSplit(Correlation.orNew(requestId), req);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("agreementId", r.agreementId());
        body.put("status", r.status());
        body.put("message", r.result().message());
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }


    @GetMapping("/{advisorId}/active")
    public ResponseEntity<Map<String, Object>> checkActive(
            @PathVariable String advisorId,
            @RequestParam(value = "business", required = false) String business,
            @RequestParam(value = "state", required = false) String state) {
        AdvisorActiveResult r = sp.checkActive(advisorId, business, state);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("advisorId", advisorId);
        body.put("status", r.status());
        body.put("registrations", r.registrations());
        body.put("states", r.states());
        body.put("active", r.active());
        body.put("message", r.result().message());
        return ResponseEntity.ok(body);
    }


    @GetMapping("/{advisorId}/payouts/{period}")
    public ResponseEntity<Map<String, Object>> payoutStatement(
            @PathVariable String advisorId,
            @PathVariable String period) {
        PayoutStatementResult r = sp.payoutStatement(advisorId, period);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("advisorId", advisorId);
        body.put("period", period);
        body.put("grossProd", r.grossProd());
        body.put("adjustedProd", r.adjustedProd());
        body.put("payout", r.payout());
        body.put("deferred", r.deferred());
        body.put("clawbacks", r.clawbacks());
        body.put("net", r.net());
        body.put("message", r.result().message());
        return ResponseEntity.ok(body);
    }

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        HttpStatus st = switch (e.result().code()) {
            case "1007", "1008", "1010", "1031" -> HttpStatus.CONFLICT;
            case "1404" -> HttpStatus.NOT_FOUND;
            default -> HttpStatus.UNPROCESSABLE_ENTITY;
        };
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("resultCode", e.result().code());
        body.put("message", e.result().message());
        return ResponseEntity.status(st).body(body);
    }
}
