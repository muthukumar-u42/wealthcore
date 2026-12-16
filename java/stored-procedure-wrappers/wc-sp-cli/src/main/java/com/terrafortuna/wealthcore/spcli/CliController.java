/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcli;

import com.terrafortuna.wealthcore.common.Correlation;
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
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * CLI stored-procedure wrapper.
 * <ul>
 *   <li>POST /api/cli/clients -> CLISP001 create client: 201 with the client id (CIP PEND); 422 mandatory data
 *       (1002), under 18 (1003), bad input (1001); 409 duplicate TIN hash + DOB (1007, body carries the existing
 *       client id).</li>
 *   <li>POST /api/cli/accounts -> CLISP002 open account. 201 with the CLI-assigned number and verification digit;
 *       the X-Request-Id header is the idempotency key (WC-SP-004: a replay returns the same account).</li>
 *   <li>GET /api/cli/accounts/{account} -> CLISP006. {account} may carry the digit ({@code AC00004417-2}) or pass
 *       {@code ?check=2}; a wrong digit is 422 CLI-BR-001.</li>
 *   <li>POST /api/cli/accounts/{account}/restrictions -> CLISP009 add (CL04, after the servicing approval): 201
 *       with the active codes; 409 already active or 5 slots in use; 422 system-owned code (1030) or closed
 *       account (1031).</li>
 *   <li>DELETE /api/cli/accounts/{account}/restrictions/{code}?user= -> CLISP009 remove: 200 with the active
 *       codes; 404 code not active.</li>
 *   <li>POST /api/cli/accounts/{account}/closure -> CLISP007 start closing (CL08): 200 status CLOSING;
 *       POST .../closure/final -> CLOSED. 409 wrong status or CLI-BR-031 blockers (listed in the message);
 *       422 already closed (1031).</li>
 *   <li>PUT /api/cli/clients/{client}/profile -> CLISP003 update profile (CL06): 200 with the profile after the
 *       save, refresh date, accounts updated and changes; blank fields keep their values; 422 bad input (1001),
 *       CLI-BR-005 margin guard (1005) or closed client (1031); 404 unknown client (1404).</li>
 *   <li>POST /api/cli/ssis -> CLISP004 add SSI (CL05, after maker-checker approval and call-back): 201 with the
 *       SSI id and the replaced SSI; 422 bad input (1001), maker = checker or call-back missing (1030), closed
 *       (1031) or RST-OFAC / RST-FRZE (1032); 404 unknown account / client (1404).</li>
 *   <li>POST /api/cli/clients/{client}/kyc-results -> CLISP005 record KYC result (CV / AD / ED / KR): 201 with
 *       CIP status, next review date, event id, restrictions lifted and accounts changed; 422 bad input or rule
 *       (1001, 1020, 1021, 1031); 404 unknown client (1404).</li>
 *   <li>POST /api/cli/accounts/{account}/beneficiaries -> CLISP008 (CL07) action A add / C change share / R
 *       remove: 200 with the beneficiary id, active count and tier totals; 409 tier over 100, tier full or duplicate
 *       name (1409); 422 bad input (1001) or closed account (1031); 404 unknown account / beneficiary (1404).</li>
 * </ul>
 * 422 business rule (1005 CLI-BR-005, 1006, 1020, 1021, 1031, 1001), 404 unknown client/account (1404),
 * 400 bad account type (1000), 503 technical. Java holds no master copy (GS-10).
 */
@RestController
@RequestMapping("/api/cli")
public class CliController {
    private final ClientSpClient sp;

    public CliController(ClientSpClient sp) {
        this.sp = sp;
    }

    @PostMapping("/accounts")
    public ResponseEntity<Map<String, Object>> open(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @RequestBody OpenAccountRequest req) {
        OpenAccountResult r = sp.openAccount(Correlation.orNew(requestId), req);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("accountNo", r.accountNo());
        body.put("checkDigit", r.checkDigit());
        body.put("display", r.accountNo() + "-" + r.checkDigit());
        body.put("status", r.status());
        body.put("resultCode", r.result().code());
        body.put("message", r.result().message());
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }

    @GetMapping("/accounts/{account}")
    public ResponseEntity<Map<String, Object>> account(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String account, @RequestParam(required = false) String check) {
        String acct = account;
        String digit = check;
        int dash = account.indexOf('-');
        if (dash > 0) {
            acct = account.substring(0, dash);
            digit = account.substring(dash + 1);
        }
        AccountInfo a = sp.account(Correlation.orNew(requestId), acct, digit);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("accountNo", a.accountNo());
        body.put("display", a.display());
        body.put("clientId", a.clientId());
        body.put("acctType", a.acctType());
        body.put("status", a.status());
        body.put("amlRating", a.amlRating());
        body.put("cipStatus", a.cipStatus());
        body.put("restrictions", a.restrictions());
        body.put("buyBlocked", a.buyBlocked());
        body.put("sellBlocked", a.sellBlocked());
        return ResponseEntity.ok(body);
    }

    @PostMapping("/accounts/{account}/restrictions")
    public ResponseEntity<Map<String, Object>> addRestriction(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String account, @RequestBody RestrictionRequest req) {
        RestrictionResult r = sp.restriction(Correlation.orNew(requestId), account, "A", req.code(), req.reason(),
                req.effTo(), req.user());
        return ResponseEntity.status(HttpStatus.CREATED).body(restrictionBody(r));
    }

    @DeleteMapping("/accounts/{account}/restrictions/{code}")
    public ResponseEntity<Map<String, Object>> removeRestriction(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String account, @PathVariable String code, @RequestParam String user) {
        RestrictionResult r = sp.restriction(Correlation.orNew(requestId), account, "R", code, null, null, user);
        return ResponseEntity.ok(restrictionBody(r));
    }

    @PostMapping("/accounts/{account}/closure")
    public ResponseEntity<Map<String, Object>> startClosing(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String account, @RequestBody ClosureRequest req) {
        return ResponseEntity.ok(closureBody(sp.closure(Correlation.orNew(requestId), account, false,
                req.finalCheckIssued(), req.user())));
    }

    @PostMapping("/accounts/{account}/closure/final")
    public ResponseEntity<Map<String, Object>> finishClosing(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String account, @RequestBody ClosureRequest req) {
        return ResponseEntity.ok(closureBody(sp.closure(Correlation.orNew(requestId), account, true,
                req.finalCheckIssued(), req.user())));
    }

    @PutMapping("/clients/{client}/profile")
    public ResponseEntity<Map<String, Object>> updateProfile(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String client, @RequestBody ProfileUpdateRequest req) {
        ProfileResult r = sp.updateProfile(Correlation.orNew(requestId), client, req);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("clientId", r.clientId());
        body.put("objective", r.objective());
        body.put("riskTolerance", r.riskTolerance());
        body.put("timeHorizon", r.timeHorizon());
        body.put("liquidityNeed", r.liquidityNeed());
        body.put("liquidNetWorth", r.liquidNetWorth());
        body.put("profileDate", r.profileDate());
        body.put("accountsUpdated", r.accountCount());
        body.put("changes", r.changeCount());
        body.put("message", r.result().message());
        return ResponseEntity.ok(body);
    }

    @PostMapping("/ssis")
    public ResponseEntity<Map<String, Object>> addSsi(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @RequestBody SsiRequest req) {
        SsiResult r = sp.addSsi(Correlation.orNew(requestId), req);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("ssiId", r.ssiId());
        body.put("replacedSsiId", r.replacedSsiId());
        body.put("accountNo", r.accountNo());
        body.put("clientId", r.clientId());
        body.put("message", r.result().message());
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }

    @PostMapping("/clients/{client}/kyc-results")
    public ResponseEntity<Map<String, Object>> recordKyc(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String client, @RequestBody KycResultRequest req) {
        KycResult r = sp.recordKyc(Correlation.orNew(requestId), client, req.resultType(), req.decision(),
                req.approver(), req.note());
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("clientId", r.clientId());
        body.put("cipStatus", r.cipStatus());
        body.put("nextReview", r.nextReview());
        body.put("eventId", r.eventId());
        body.put("restrictionsLifted", r.liftedCount());
        body.put("accountsChanged", r.accountsChangedCount());
        body.put("message", r.result().message());
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }

    @PostMapping("/accounts/{account}/beneficiaries")
    public ResponseEntity<Map<String, Object>> beneficiary(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String account, @RequestBody BeneficiaryRequest req) {
        BeneficiaryResult r = sp.beneficiary(Correlation.orNew(requestId), account, req);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("accountNo", r.accountNo());
        body.put("beneficiaryId", r.beneficiaryId());
        body.put("activeCount", r.activeCount().isBlank() ? 0 : Integer.parseInt(r.activeCount()));
        body.put("primaryTotal", r.primaryTotal());
        body.put("contingentTotal", r.contingentTotal());
        body.put("message", r.result().message());
        return ResponseEntity.ok(body);
    }

    @PostMapping("/clients")
    public ResponseEntity<Map<String, Object>> createClient(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @RequestBody CreateClientRequest req) {
        CreateClientResult r = sp.createClient(Correlation.orNew(requestId), req);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("clientId", r.clientId());
        body.put("status", r.status());
        body.put("cipStatus", r.cipStatus());
        body.put("message", r.result().message());
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }

    private static Map<String, Object> closureBody(ClosureResult r) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("accountNo", r.accountNo());
        body.put("status", r.status());
        body.put("message", r.result().message());
        return body;
    }

    private static Map<String, Object> restrictionBody(RestrictionResult r) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("accountNo", r.accountNo());
        body.put("restrictionId", r.restrictionId());
        body.put("activeRestrictions", r.active());
        body.put("message", r.result().message());
        return body;
    }

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        HttpStatus st = switch (e.result().code()) {
            case "1404" -> HttpStatus.NOT_FOUND;
            case "1409", "1007" -> HttpStatus.CONFLICT;
            case "1000" -> HttpStatus.BAD_REQUEST;
            default -> HttpStatus.UNPROCESSABLE_ENTITY;
        };
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("resultCode", e.result().code());
        body.put("ruleId", e.ruleId());
        body.put("message", e.result().message());
        String msg = e.result().message();
        int at = msg == null ? -1 : msg.indexOf("EXISTING ");
        if ("1007".equals(e.result().code()) && at >= 0) {
            body.put("existingClientId", msg.substring(at + 9).strip());
        }
        return ResponseEntity.status(st).body(body);
    }

    @ExceptionHandler(WcException.Technical.class)
    ResponseEntity<Map<String, Object>> technical(WcException.Technical e) {
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of(
                "resultCode", e.result().code(), "message", e.result().message()));
    }
}
