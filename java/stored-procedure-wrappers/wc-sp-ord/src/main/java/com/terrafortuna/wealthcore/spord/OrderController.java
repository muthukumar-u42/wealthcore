/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import com.terrafortuna.wealthcore.common.Correlation;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.OrderSpClient;
import com.terrafortuna.wealthcore.spclient.SubmitOrderRequest;
import com.terrafortuna.wealthcore.spclient.SubmitOrderResult;
import jakarta.validation.Valid;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * POST /api/orders -> ORDSP001. 201 with the order id; 422 with the rule id on a business reject;
 * 503 on a technical failure. X-WC-Request-Id is the idempotency key: a repeat returns the first result.
 */
@RestController
@RequestMapping("/api/orders")
public class OrderController {
    private final OrderSpClient sp;

    public OrderController(OrderSpClient sp) {
        this.sp = sp;
    }

    @PostMapping
    @Transactional
    public ResponseEntity<Map<String, Object>> submit(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @RequestHeader(value = Correlation.CORRELATION_HEADER, required = false) String correlationId,
            @Valid @RequestBody OrderTicket t) {
        String rid = Correlation.orNew(requestId);
        SubmitOrderResult r = sp.submitOrder(new SubmitOrderRequest(rid, t.accountNo(), t.side(), t.securityId(),
                t.quantity(), t.orderType(), t.limitPrice(), t.timeInForce(), t.solicited(), t.enteredBy(),
                t.channel()));
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("orderId", r.orderId());
        body.put("resultCode", r.result().code());
        body.put("message", r.result().message());
        body.put("requestId", rid);
        body.put("correlationId", Correlation.orNew(correlationId));
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        return ResponseEntity.unprocessableEntity().body(Map.of(
                "resultCode", e.result().code(), "ruleId", e.ruleId(), "message", e.result().message()));
    }

    @ExceptionHandler(WcException.Technical.class)
    ResponseEntity<Map<String, Object>> technical(WcException.Technical e) {
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of(
                "resultCode", e.result().code(), "message", e.result().message()));
    }
}
