/* SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - Apache-2.0 - synthetic data */
package com.terrafortuna.wealthcore.sptrd;

import com.terrafortuna.wealthcore.common.Correlation;
import com.terrafortuna.wealthcore.common.WcException;
import com.terrafortuna.wealthcore.spclient.CancelRequestResult;
import com.terrafortuna.wealthcore.spclient.ChargesQuery;
import com.terrafortuna.wealthcore.spclient.ChargesWhatIf;
import com.terrafortuna.wealthcore.spclient.ReprintResult;
import com.terrafortuna.wealthcore.spclient.TradeBlotterPage;
import com.terrafortuna.wealthcore.spclient.TradeInfo;
import com.terrafortuna.wealthcore.spclient.TradeSpClient;
import java.util.LinkedHashMap;
import jakarta.validation.Valid;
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
 * TRD stored-procedure wrapper. Trades are the nightly DB2 mirror of TRDMAST (TRDB2900 / JTRDDBMR).
 * <ul>
 *   <li>GET /api/trades/{tradeId} -> TRDSP001 inquiry: 200 with amounts, charges total, status / stage, confirm
 *       number and the original trade of a cancel record; 404 unknown trade (1404).</li>
 *   <li>GET /api/trades?account=|advisor=[&amp;from=yyyyMMdd][&amp;to=][&amp;status=][&amp;after=][&amp;size=20] ->
 *       TRDSP005 blotter: one page, newest trade date first, with more / nextKey (keyset); 400 bad filter (1001).</li>
 *   <li>POST /api/trades/{tradeId}/cancel-requests -> TRDSP003 maker (TR06): 201 with the cancel request id,
 *       status PE; 403 maker not TRD-OPS (1403); 404 unknown trade; 409 already cancelled / open request.</li>
 *   <li>POST /api/trades/cancel-requests/{cancelReqId}/decision -> TRDSP004 checker (TR07): 200 AP / RJ; 403
 *       checker not TRD-SUP or checker = maker (GS-27); 404 unknown request; 409 not pending.</li>
 *   <li>POST /api/trades/{tradeId}/confirm-reprints -> TRDSP002 (TR05): 202 with the reprint id and confirm
 *       number; 404 unknown trade; 409 no confirm issued yet or a reprint already queued.</li>
 *   <li>POST /api/trades/charges-what-if -> TRDSP006: principal, commission, SEC / TAF, handling and net as the
 *       booking chain would charge them (TRD-BR-030..037); 404 unknown account / security / schedule.</li>
 * </ul>
 * Other business rejects are 422 with the rule id; technical failures 503.
 */
@RestController
@RequestMapping("/api/trades")
public class TradeController {
    private final TradeSpClient sp;

    public TradeController(TradeSpClient sp) {
        this.sp = sp;
    }

    @GetMapping("/{tradeId}")
    public ResponseEntity<Map<String, Object>> trade(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String tradeId) {
        String rid = Correlation.orNew(requestId);
        TradeInfo t = sp.trade(rid, tradeId);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("tradeId", t.tradeId());
        body.put("orderId", t.orderId());
        body.put("accountNo", t.accountNo());
        body.put("side", t.side());
        body.put("securityId", t.securityId());
        body.put("symbol", t.symbol());
        body.put("tradeDate", t.tradeDate());
        body.put("settleDate", t.settleDate());
        body.put("filledQty", t.filledQty());
        body.put("avgPrice", t.avgPrice());
        body.put("principal", t.principal());
        body.put("accruedInterest", t.accruedInterest());
        body.put("commission", t.commission());
        body.put("secFee", t.secFee());
        body.put("tafFee", t.tafFee());
        body.put("otherFee", t.otherFee());
        body.put("totalCharges", t.totalCharges());
        body.put("netAmount", t.netAmount());
        body.put("status", t.status());
        body.put("stage", t.stage());
        body.put("confirmNo", t.confirmNo());
        body.put("cancelRecord", t.cancelRecord());
        body.put("origTradeId", t.origTradeId());
        body.put("advisorId", t.advisorId());
        body.put("requestId", rid);
        return ResponseEntity.ok(body);
    }

    @GetMapping
    public ResponseEntity<Map<String, Object>> blotter(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @RequestParam(required = false) String account, @RequestParam(required = false) String advisor,
            @RequestParam(required = false) String from, @RequestParam(required = false) String to,
            @RequestParam(required = false) String status, @RequestParam(required = false) String after,
            @RequestParam(defaultValue = "20") int size) {
        String rid = Correlation.orNew(requestId);
        boolean byAccount = account != null && !account.isBlank();
        TradeBlotterPage p = sp.blotter(rid, byAccount ? "A" : "V", byAccount ? account : advisor, from, to, status,
                after, size);
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("rows", p.rows());
        body.put("count", p.rows().size());
        body.put("more", p.more());
        body.put("nextKey", p.more() ? p.nextKey() : null);
        body.put("message", p.result().message());
        body.put("requestId", rid);
        return ResponseEntity.ok(body);
    }

    @PostMapping("/{tradeId}/cancel-requests")
    public ResponseEntity<Map<String, Object>> requestCancel(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String tradeId, @Valid @RequestBody CancelRequest req) {
        String rid = Correlation.orNew(requestId);
        CancelRequestResult r = sp.requestCancel(rid, tradeId, req.type(), req.maker(), req.makerRole(),
                req.reasonCode(), req.reasonText());
        return ResponseEntity.status(HttpStatus.CREATED).body(cancelBody(r, rid));
    }

    @PostMapping("/cancel-requests/{cancelReqId}/decision")
    public ResponseEntity<Map<String, Object>> decideCancel(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String cancelReqId, @Valid @RequestBody CancelDecision req) {
        String rid = Correlation.orNew(requestId);
        CancelRequestResult r = sp.decideCancel(rid, cancelReqId, req.decision(), req.checker(), req.checkerRole(),
                req.text());
        return ResponseEntity.ok(cancelBody(r, rid));
    }

    @PostMapping("/{tradeId}/confirm-reprints")
    public ResponseEntity<Map<String, Object>> reprint(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @PathVariable String tradeId, @Valid @RequestBody ReprintRequest req) {
        String rid = Correlation.orNew(requestId);
        ReprintResult r = sp.reprint(rid, tradeId, req.requestedBy(), req.delivery());
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("reprintId", r.reprintId());
        body.put("tradeId", r.tradeId());
        body.put("confirmNo", r.confirmNo());
        body.put("message", r.result().message());
        body.put("requestId", rid);
        return ResponseEntity.status(HttpStatus.ACCEPTED).body(body);
    }

    @PostMapping("/charges-what-if")
    public ResponseEntity<Map<String, Object>> charges(
            @RequestHeader(value = Correlation.REQUEST_HEADER, required = false) String requestId,
            @Valid @RequestBody ChargesRequest req) {
        String rid = Correlation.orNew(requestId);
        ChargesWhatIf c = sp.charges(rid, new ChargesQuery(req.accountNo(), req.securityId(), req.side(),
                req.quantity(), req.price(), req.accruedInterest(), req.tradeDate(), req.scheduleId(), req.eDelivery(),
                req.householdAum()));
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("principal", c.principal());
        body.put("commission", c.commission());
        body.put("secFee", c.secFee());
        body.put("tafFee", c.tafFee());
        body.put("handling", c.handling());
        body.put("totalCharges", c.totalCharges());
        body.put("netAmount", c.netAmount());
        body.put("waiverCode", c.waiverCode().isEmpty() ? null : c.waiverCode());
        body.put("scheduleUsed", c.scheduleUsed());
        body.put("assetClass", c.assetClass());
        body.put("requestId", rid);
        return ResponseEntity.ok(body);
    }

    private static Map<String, Object> cancelBody(CancelRequestResult r, String rid) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("cancelRequestId", r.cancelReqId());
        body.put("tradeId", r.tradeId());
        body.put("status", r.status());
        body.put("message", r.result().message());
        body.put("requestId", rid);
        return body;
    }

    @ExceptionHandler(WcException.BusinessRule.class)
    ResponseEntity<Map<String, Object>> rejected(WcException.BusinessRule e) {
        HttpStatus st = switch (e.result().code()) {
            case "1001" -> HttpStatus.BAD_REQUEST;
            case "1403" -> HttpStatus.FORBIDDEN;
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
