/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spcsh;

import com.terrafortuna.wealthcore.common.Correlation;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.CashBalance;
import com.terrafortuna.wealthcore.spclient.CashSpClient;
import com.terrafortuna.wealthcore.spclient.WithdrawalCheck;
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
 * CSH stored-procedure wrapper.
 * <ul>
 *   <li>GET /api/cash/{accountNo}/balances[?asOf=YYYYMMDD] -> CSHSP001: buckets + available cash (CSH-BR-001).</li>
 *   <li>GET /api/cash/{accountNo}/available-to-withdraw?amount= -> CSHSP002: 200 allowed, or 422 with the
 *       available amount when the amount is above it (1422) or the account is restricted (1423).</li>
 * </ul>
 * 404 for an unknown account (1404), 400 for a negative amount (1400), 503 for technical failures.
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

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        HttpStatus st = switch (e.result().code()) {
            case "1404" -> HttpStatus.NOT_FOUND;
            case "1400" -> HttpStatus.BAD_REQUEST;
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
