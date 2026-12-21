/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcsh;

import com.terrafortuna.wealthcore.common.Correlation;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.CaCashPosting;
import com.terrafortuna.wealthcore.spclient.CashActivityPage;
import com.terrafortuna.wealthcore.spclient.CashBalance;
import com.terrafortuna.wealthcore.spclient.CashSpClient;
import com.terrafortuna.wealthcore.spclient.WireApproval;
import com.terrafortuna.wealthcore.spclient.WireRequest;
import com.terrafortuna.wealthcore.spclient.WithdrawalCheck;
import java.math.BigDecimal;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * CSH stored-procedure wrapper.
 * <ul>
 *   <li>GET /api/cash/{accountNo}/balances[?asOf=YYYYMMDD] -> CSHSP001: buckets + available cash (CSH-BR-001).</li>
 *   <li>GET /api/cash/{accountNo}/available-to-withdraw?amount= -> CSHSP002: 200 allowed, or 422 with the
 *       available amount when the amount is above it (1422) or the account is restricted (1423).</li>
 *   <li>POST /api/cash/{accountNo}/wires {amount, beneficiaryId, beneAdded, thirdParty, loaRef, maker} -> CSHSP003:
 *       201 with the PENDING wire and its call-back / checker requirements (CSH-BR-031/032).</li>
 *   <li>POST /api/cash/wires/{wireId}/approve {checker, callbackDone} -> CSHSP005: 200 AWAIT2 or APPROVED; 403 when
 *       the checker is the maker or the first checker (1030), 409 when the wire is not awaiting approval (1409),
 *       422 when the call-back is not confirmed (1033) (GS-31).</li>
 * </ul>
 *   <li>POST /api/cash/{accountNo}/ca-postings {eventId, amount, valueDate, moveType} -> CSHSP004: 201 with the
 *       movement id and balances after the corporate-action cash credit (CPA-BR-050); 409 when the amount differs
 *       from the entitlement or the event is already posted (1409), 422 when the entitlement is HELD-SHORT (1451,
 *       CPA-BR-051).</li>
 *   <li>GET /api/cash/{accountNo}/activity[?type=&from=YYYYMMDD&to=YYYYMMDD&after=&pageSize=] -> CSHSP006: 200 with
 *       the filter totals (movements, credits, debits, net) and one page of movements, newest first (CS04 API).</li>
 * 404 for an unknown account or wire (1404), 400 for a bad amount (1400), 503 for technical failures.
 */
@RestController
@RequestMapping("/api/cash")
public class CashController {
    private final CashSpClient sp;

    public CashController(CashSpClient sp) {
        this.sp = sp;
    }

    @GetMapping("/{accountNo}/balances")
    public ResponseEntity<Map<String, Object>> balances(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String accountNo, @RequestParam(required = false) String asOf) {
        CashBalance b = sp.balances(Correlation.orNew(requestId), accountNo, asOf);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("accountNo", b.accountNo());
        body.put("busDate", b.busDate());
        body.put("cash", b.cash());
        body.put("sweep", b.sweep());
        body.put("marginDebit", b.marginDebit());
        body.put("short", b.shortBalance());
        body.put("pendingCredit", b.pendingCredit());
        body.put("pendingDebit", b.pendingDebit());
        body.put("available", b.available());
        return ResponseEntity.ok(body);
    }

    @GetMapping("/{accountNo}/available-to-withdraw")
    public ResponseEntity<Map<String, Object>> availableToWithdraw(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String accountNo, @RequestParam(defaultValue = "0") BigDecimal amount) {
        WithdrawalCheck w = sp.availableToWithdraw(Correlation.orNew(requestId), accountNo, amount);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("accountNo", w.accountNo());
        body.put("requested", w.requested());
        body.put("available", w.available());
        body.put("allowed", w.allowed());
        body.put("blocked", w.blocked());
        body.put("blockReason", w.blockReason());
        body.put("resultCode", w.result().code());
        body.put("ruleId", w.result().ruleId());
        body.put("message", w.result().message());
        return ResponseEntity.status(w.allowed() ? HttpStatus.OK : HttpStatus.UNPROCESSABLE_ENTITY).body(body);
    }

    public record WireBody(BigDecimal amount, String beneficiaryId, String beneAdded, Boolean thirdParty,
            String loaRef, String maker) {
    }

    public record ApproveBody(String checker, Boolean callbackDone) {
    }

    @PostMapping("/{accountNo}/wires")
    public ResponseEntity<Map<String, Object>> requestWire(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String accountNo, @RequestBody WireBody b) {
        WireRequest w = sp.requestWire(Correlation.orNew(requestId), accountNo, b.amount(), b.beneficiaryId(),
                b.beneAdded(), Boolean.TRUE.equals(b.thirdParty()), b.loaRef(), b.maker());
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("wireId", w.wireId());
        body.put("status", w.status());
        body.put("callbackRequired", w.callbackRequired());
        body.put("checkersRequired", w.checkersRequired());
        body.put("message", w.result().message());
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }

    @PostMapping("/wires/{wireId}/approve")
    public ResponseEntity<Map<String, Object>> approveWire(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String wireId, @RequestBody ApproveBody b) {
        WireApproval a = sp.approveWire(Correlation.orNew(requestId), wireId, b.checker(),
                Boolean.TRUE.equals(b.callbackDone()));
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("wireId", a.wireId());
        body.put("status", a.status());
        body.put("released", a.released());
        body.put("message", a.result().message());
        return ResponseEntity.ok(body);
    }

    public record CaPostingBody(String eventId, BigDecimal amount, String valueDate, String moveType) {
    }

    @PostMapping("/{accountNo}/ca-postings")
    public ResponseEntity<Map<String, Object>> postCaCash(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String accountNo, @RequestBody CaPostingBody b) {
        CaCashPosting p = sp.postCaCash(Correlation.orNew(requestId), accountNo, b.eventId(), b.amount(),
                b.valueDate(), b.moveType());
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("accountNo", accountNo);
        body.put("moveId", p.moveId());
        body.put("cashAfter", p.cashAfter());
        body.put("availableAfter", p.availableAfter());
        body.put("message", p.result().message());
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }

    @GetMapping("/{accountNo}/activity")
    public ResponseEntity<Map<String, Object>> activity(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String accountNo, @RequestParam(required = false) String type,
            @RequestParam(required = false) String from, @RequestParam(required = false) String to,
            @RequestParam(required = false) String after, @RequestParam(defaultValue = "0") int pageSize) {
        CashActivityPage p = sp.activity(Correlation.orNew(requestId), accountNo, type, from, to, after, pageSize);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("accountNo", accountNo);
        body.put("total", p.total());
        body.put("credits", p.credits());
        body.put("debits", p.debits());
        body.put("net", p.net());
        body.put("rows", p.rows());
        body.put("more", p.more());
        body.put("nextKey", p.nextKey());
        body.put("message", p.result().message());
        return ResponseEntity.ok(body);
    }

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        HttpStatus st = switch (e.result().code()) {
            case "1404" -> HttpStatus.NOT_FOUND;
            case "1400" -> HttpStatus.BAD_REQUEST;
            case "1030" -> HttpStatus.FORBIDDEN;
            case "1409" -> HttpStatus.CONFLICT;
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
