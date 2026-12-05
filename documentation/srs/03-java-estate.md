# Volume 03 — Java Estate (Complementary Services)
WealthCore SRS v2.0 · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · Synthetic data

## 1. Principles
| ID | Rule |
|---|---|
| JV-001 | Java never owns a book-of-record entity. Writes to mainframe-owned data go only through a COBOL DB2 stored procedure (sync) or an owner inbound queue (async). |
| JV-002 | Java may own **workflow state** (drafts, approvals in flight, documents, notifications, UI preferences) in its own schema `WCJ_*`. |
| JV-003 | Shadow calculations are labelled `SHADOW`, are never shown to clients as official values, and exist only for legacy/modern comparison (REC-BR-023). |
| JV-004 | Money uses `BigDecimal` (scale 2, HALF_UP; regulatory fees CEILING). Dates use `LocalDate` business dates from `REFSP010`, never the system clock. |
| JV-005 | Every request carries `X-WC-Correlation-Id` and `X-WC-Request-Id` (idempotency key passed to the SP `request_id`). |

## 2. Maven multi-module layout
```
wealthcore-java/
  pom.xml                       (Java 21, Spring Boot 3.3.x BOM, Spring Batch 5)
  wc-common/                    BigDecimal money, business-date client, error contract, correlation filter
  wc-copybook-mapper/           generated from copybooks/*.cpy (packed decimal, EBCDIC/ASCII, OCCURS → List)
  wc-sp-client/                 SimpleJdbcCall wrappers per SP, result-code → exception mapping
  wc-messaging/                 Artemis config, outbox, inbox dedup, event envelope
  wc-security/                  roles ↔ RACF-style profiles, maker-checker support
  app-client-onboarding/        Thymeleaf + REST
  app-advisor-management/
  app-advisor-workstation/      order entry portal
  app-reporting-portal/
  app-market-data-gateway/
  app-event-hub/
  app-surveillance-dashboard/   read-only
  app-operations-console/
  app-document-service/
  app-shadow-calc/              Spring Batch shadow runners + services
  app-analytics-batch/          Spring Batch analytics
  wc-it-tests/                  Testcontainers PostgreSQL 16 + Artemis + GnuCOBOL SP bridge
```

## 3. Applications
| App | Key capabilities | Representative REST endpoints | Mainframe calls / events |
|---|---|---|---|
| Client Onboarding | Multi-step intake, document upload, e-sign (simulated), risk-based approvals (branch → Compliance for HIGH AML), periodic review worklist | `POST /api/onboarding/applications`, `POST …/{id}/documents`, `POST …/{id}/submit`, `POST …/{id}/approve` | `CLISP001`, `CLISP002`, `CLISP005`; consumes `WC.EVT.CLI.ACCOUNT.OPENED` |
| Advisor Management | Advisor onboarding, licences, teams, split agreements with multi-party approval, payout statement viewer | `POST /api/advisors`, `POST /api/split-agreements`, `GET /api/advisors/{id}/payouts/{period}` | `ADVSP001`–`ADVSP006` |
| Advisor Workstation | Order ticket, pre-trade what-if, warning acknowledgement, blotter, fee proposal, lot what-if | `POST /api/orders`, `POST /api/orders/what-if`, `POST /api/orders/{id}/ack` | `ORDSP001/004/007`, `FEESP003`, `POSSP005`, `RSKSP001` |
| Reporting Portal | Search/view statements, confirms, tax forms; e-delivery; dashboards on extracts | `GET /api/documents?account=…`, `GET /api/analytics/aum` | `RPTSP001–006`; reads RPT extracts |
| Market Data Gateway | Vendor file ingest (CSV/JSON), schema checks, conversion to the fixed REF format with `WCFILHDR` | `POST /api/marketdata/files` (ops upload) | Writes `PRICEIN` file; no business validation |
| Event Hub | MQ ↔ topic bridge, outbox relay, replay by correlation ID | `GET /api/events/{correlationId}` | All `WC.EVT.*` |
| Surveillance Dashboard | Read-only patterns (§7) | `GET /api/surveillance/alerts` | Reads extracts; AML alert disposition via `CLISP005` |
| Operations Console | CA 7 status mirror, run-control view, restart requests (maker-checker), break workflow, close checklist | `POST /api/ops/restart-requests`, `POST /api/rec/breaks/{id}/actions` | `RECSP004/005`, `GLXSP006`, writes restart request file for the orchestrator |
| Document Service | Object storage abstraction (S3-style API, local filesystem adapter), PDF rendering from print streams, object lock, retention | `PUT /api/objects/{key}`, `GET …` | Consumes RPT print streams |
| Shadow Calc | `CommissionService`, `RegFeeService`, `AccruedInterestService`, `LotReliefService`, `AdvisoryFeeService`, `PayoutGridService`, `SweepInterestService`, `PerformanceService`, `MarginService`, `AllocationService` | internal | Writes `WCP.REC.JRECSHDW.SHADOWIN` |
| Analytics Batch | Brinson-Fachler attribution, historical VaR backtest, data-quality profiling | — | Reads GDG extracts |

**Endpoint floor:** 120 (≈ 8–15 per app). **Event types floor:** 70 (≈ 4–5 per mainframe app).

## 4. Stored-procedure invocation pattern
```java
// wc-sp-client — illustrative
public OpenAccountResult openAccount(OpenAccountRequest r) {
    SimpleJdbcCall call = new SimpleJdbcCall(jdbc)
        .withSchemaName("WCP").withProcedureName("CLISP002")
        .declareParameters(
            new SqlParameter("P_CLIENT_ID", Types.CHAR),
            new SqlParameter("P_ACCT_TYPE", Types.CHAR),
            new SqlParameter("P_ADVISOR_ID", Types.CHAR),
            new SqlParameter("P_REQUEST_JSON", Types.VARCHAR),
            new SqlOutParameter("P_ACCOUNT_NO", Types.CHAR),
            new SqlOutParameter("P_RESULT_CODE", Types.CHAR),
            new SqlOutParameter("P_RESULT_MSG", Types.VARCHAR));
    Map<String,Object> out = call.execute(r.clientId(), r.acctType(), r.advisorId(), r.json());
    return SpResult.map(out);   // 0000 ok; 1xxx -> BusinessRuleException(ruleId); 8xxx -> TechnicalException
}
```
| Rule | Requirement |
|---|---|
| JV-SP-01 | Spring `@Transactional` owns the commit (`COMMIT ON RETURN NO`). |
| JV-SP-02 | Retries only on `8xxx`/SQLSTATE 40001 deadlock, max 3, with the **same** request ID (the SP is idempotent, WC-SP-004). |
| JV-SP-03 | Contract tests per SP: golden inputs → expected result codes and outputs, run against PostgreSQL + GnuCOBOL bridge locally (AC-14). |

## 5. Messaging (ActiveMQ Artemis locally, IBM MQ reference)
| Kind | Name | Notes |
|---|---|---|
| Command queues | `WC.<APP>.IN.<FUNC>` e.g. `WC.TRD.IN.EXEC`, `WC.CSH.IN.WIRE` | Persistent; consumer = mainframe program (local: GnuCOBOL listener via `wc-mqbridge`) |
| Event topics | `WC.EVT.<APP>.<ENTITY>.<VERB>` | Envelope: `eventId`, `eventType`, `occurredAt` (UTC), `businessDate`, `runId`, `correlationId`, `layoutVersion`, `payload` |
| DLQ | `DLQ.<queue>` | After 5 redeliveries; Ops Console replay |
| Outbox | `WCJ_OUTBOX` | Java publishes through a transactional outbox; mainframe publishes via the `WC_EVENT_OUTBOX` DB2 table relayed by Event Hub |
| Inbox dedup | `WCJ_INBOX(event_id)` | Exactly-once processing |

## 6. Copybook mapper
`wc-copybook-mapper` generates Java records from `copybooks/*.cpy` at build time (Maven plugin `wc-cpy-maven-plugin`). It supports PIC X/9, COMP-3 (packed), COMP (binary big-endian), signed zoned decimal (overpunch), OCCURS (fixed), REDEFINES (as alternative views), and EBCDIC (Cp037) ↔ UTF-8. The generated `WcTradeRecord` round-trips a 3,000-byte record byte for byte (unit test with GT-001 images after each stage).

## 7. Read-only surveillance patterns (Surveillance Dashboard)
| ID | Pattern | Logic |
|---|---|---|
| SV-01 | Excessive trading | ORD-BR-036 metrics trend; turnover > 4 or cost/equity > 15% |
| SV-02 | Marking the close | Client buys in the last 10 minutes on ≥ 3 days in 10 for the same illiquid security (ADV < 50k) |
| SV-03 | Wash/self-match | Same beneficial owner on both sides within 60 s |
| SV-04 | Structuring | Cash-equivalent deposits $8,000–$9,999 on ≥ 3 days in 10 business days |
| SV-05 | Rapid movement of funds | Deposit followed by ≥ 90% withdrawal to a third party within 5 days |
| SV-06 | Concentration drift | Accounts > 35% single issuer with risk tolerance ≤ 2 |
| SV-07 | Unsuitable override frequency | Supervisor overrides (ORD-BR-038) > 5 per advisor per month |
Alerts are dispositioned in Java (workflow state), and any account-level action (restriction) is requested through `CLISP009`.

## 8. Spring Batch jobs (floor 30; representative)
`shadowCommissionJob`, `shadowRegFeeJob`, `shadowAccruedInterestJob`, `shadowLotReliefJob`, `shadowAdvisoryFeeJob`, `shadowPayoutJob`, `shadowSweepJob`, `shadowPerformanceJob`, `shadowMarginJob`, `shadowAllocationJob`, `shadowFileAssembleJob` (writes `SHADOWIN`), `attributionJob`, `varBacktestJob`, `dqProfileJob`, `aumTrendJob`, `productionDashboardJob`, `statementRenderJob`, `confirmRenderJob`, `taxFormRenderJob`, `eDeliveryNotifyJob`, `retentionSweepJob`, `legalHoldIndexJob`, `marketDataIngestJob`, `vendorCaIngestJob`, `eventReplayJob`, `outboxPurgeJob`, `kycReviewWorklistJob`, `alertScanJob` (SV-01–07), `breakSlaJob`, `opsRunMirrorJob`. Each Spring Batch job uses chunk size 500, a JobRepository on PostgreSQL, and restartability from the last committed chunk (mirrors the COBOL commit model).

## 9. Security
Spring Security with role → authority mapping that mirrors the RACF-style profiles in `06-security-and-controls.md`. Maker-checker is enforced twice: in the Java UI (the same user cannot approve) **and** in the SP (checker ≠ maker, rejected with `1xxx`), so the mainframe stays authoritative.

## 10. Observability and testing
JSON logs with `runId`/`correlationId`; Micrometer metrics; OpenTelemetry traces across the SP bridge. Tests: unit (≥ 80% line coverage on shadow services), contract tests for all 96 SPs, end-to-end golden trades GT-001/002/003 through Java → mainframe → events.
