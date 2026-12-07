/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.spord;

import com.terrafortuna.wealthcore.common.Correlation;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.AckWarningResult;
import com.terrafortuna.wealthcore.spclient.AmendOrderResult;
import com.terrafortuna.wealthcore.spclient.BlotterPage;
import com.terrafortuna.wealthcore.spclient.CancelOrderResult;
import com.terrafortuna.wealthcore.spclient.OrderSpClient;
import com.terrafortuna.wealthcore.spclient.OrderStatus;
import com.terrafortuna.wealthcore.spclient.SubmitOrderRequest;
import com.terrafortuna.wealthcore.spclient.SubmitOrderResult;
import jakarta.validation.Valid;
import java.util.LinkedHashMap;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * ORD stored-procedure wrapper.
 * <ul>
 *   <li>POST /api/orders -> ORDSP001 submit: 201 with the order id; when suitability warns (ORD-BR-030..036)
 *       the order is held for acknowledgement: suitability HELD plus the warning rule ids. A solicited
 *       suitability fail is a 422 (1030..1036).</li>
 *   <li>POST /api/orders/check -> ORDSP004 what-if: 200 when every pre-trade check passes.</li>
 *   <li>GET /api/orders/blotter?account=|enteredBy=[&amp;status=OP][&amp;after=][&amp;size=20] -> ORDSP006: one
 *       page newest first with more / nextKey (keyset); 422 on a bad filter (1001).</li>
 *   <li>GET /api/orders/{orderId} -> ORDSP005 status: 200, or 404 (1404).</li>
 *   <li>POST /api/orders/{orderId}/amend -> ORDSP002: 200 with status NW (re-checked); 404 (1404); 409 not
 *       amendable / changed meanwhile (1409); 422 nothing to amend or a submit rule fails.</li>
 *   <li>POST /api/orders/{orderId}/cancel -> ORDSP003: 200 with status CX; 404 (1404); 409 (1409).</li>
 *   <li>POST /api/orders/{orderId}/ack -> ORDSP007 acknowledge suitability warning(s) on a held order: 200 with
 *       the warnings still open and suitResult (WA = released for routing); 404 order/warning unknown (1404);
 *       409 not open or already acknowledged (1409); 422 wrong ack type for the solicited flag (1001).</li>
 * </ul>
 * Other business rejects are 422 with the rule id; technical failures 503. X-WC-Request-Id is the
 * idempotency key (WC-SP-004): a repeat returns the first result.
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
        body.put("suitability", r.heldForAcknowledgement() ? "HELD" : "PASSED");
        body.put("warnings", r.suitabilityHits());
        body.put("requestId", rid);
        body.put("correlationId", Correlation.orNew(correlationId));
        return ResponseEntity.status(HttpStatus.CREATED).body(body);
    }

    @PostMapping("/check")
    public ResponseEntity<Map<String, Object>> check(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @Valid @RequestBody OrderTicket t) {
        String rid = Correlation.orNew(requestId);
        var r = sp.checkOrder(new SubmitOrderRequest(rid, t.accountNo(), t.side(), t.securityId(), t.quantity(),
                t.orderType(), t.limitPrice(), t.timeInForce(), t.solicited(), t.enteredBy(), t.channel()));
        return ResponseEntity.ok(Map.of("resultCode", r.code(), "message", r.message(), "requestId", rid));
    }

    @GetMapping("/{orderId}")
    public ResponseEntity<Map<String, Object>> status(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String orderId) {
        OrderStatus s = sp.orderStatus(Correlation.orNew(requestId), orderId);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("orderId", s.orderId());
        body.put("status", s.status());
        body.put("accountNo", s.accountNo());
        body.put("side", s.side());
        body.put("securityId", s.securityId());
        body.put("quantity", s.quantity());
        body.put("orderType", s.orderType());
        body.put("limitPrice", s.limitPrice());
        body.put("timeInForce", s.timeInForce());
        body.put("createdTs", s.createdTs());
        return ResponseEntity.ok(body);
    }

    @GetMapping("/blotter")
    public ResponseEntity<Map<String, Object>> blotter(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @RequestParam(required = false) String account, @RequestParam(required = false) String enteredBy,
            @RequestParam(defaultValue = "") String status, @RequestParam(required = false) String after,
            @RequestParam(defaultValue = "20") int size) {
        if ((account == null) == (enteredBy == null)) {
            return ResponseEntity.badRequest().body(Map.of("message", "give exactly one of account or enteredBy"));
        }
        BlotterPage p = account != null
                ? sp.blotter(Correlation.orNew(requestId), "A", account, status, after, size)
                : sp.blotter(Correlation.orNew(requestId), "U", enteredBy, status, after, size);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("orders", p.rows());
        body.put("more", p.more());
        body.put("nextKey", p.more() ? p.nextKey() : null);
        body.put("message", p.result().message());
        return ResponseEntity.ok(body);
    }

    @PostMapping("/{orderId}/amend")
    @Transactional
    public ResponseEntity<Map<String, Object>> amend(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String orderId, @Valid @RequestBody AmendRequest a) {
        String rid = Correlation.orNew(requestId);
        AmendOrderResult r = sp.amendOrder(rid, orderId, a.quantity(), a.limitPrice(), a.tif(), a.enteredBy(),
                a.reason());
        return ResponseEntity.ok(Map.of("orderId", r.orderId(), "status", r.status(),
                "resultCode", r.result().code(), "message", r.result().message(), "requestId", rid));
    }

    @PostMapping("/{orderId}/cancel")
    @Transactional
    public ResponseEntity<Map<String, Object>> cancel(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String orderId, @Valid @RequestBody CancelRequest c) {
        String rid = Correlation.orNew(requestId);
        CancelOrderResult r = sp.cancelOrder(rid, orderId, c.enteredBy(), c.reason());
        return ResponseEntity.ok(Map.of("orderId", r.orderId(), "status", r.status(),
                "resultCode", r.result().code(), "message", r.result().message(), "requestId", rid));
    }

    @PostMapping("/{orderId}/ack")
    @Transactional
    public ResponseEntity<Map<String, Object>> acknowledge(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String orderId, @Valid @RequestBody AckRequest a) {
        String rid = Correlation.orNew(requestId);
        AckWarningResult r = sp.acknowledgeWarning(rid, orderId, a.ruleId(), a.ackType(), a.ackBy(), a.text());
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("orderId", r.orderId());
        body.put("remaining", r.remaining());
        body.put("suitResult", r.suitResult());
        body.put("released", r.released());
        body.put("resultCode", r.result().code());
        body.put("message", r.result().message());
        body.put("requestId", rid);
        return ResponseEntity.ok(body);
    }

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        HttpStatus st = switch (e.result().code()) {
            case "1404" -> HttpStatus.NOT_FOUND;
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
