| Lvl | Field | PIC | Usage | Offset | Len | Stage | Description |
|---|---|---|---|---:|---:|---|---|
| 05 | `TR-HEADER` |  |  | 1 | 141 | ALL | Record header and control (written by ORD, maintained by every stage) |
| 10 | `TR-REC-TYPE` | X(2) |  | 1 | 2 | ALL | Constant 'TR' |
| 10 | `TR-LAYOUT-VER` | 9(3) |  | 3 | 3 | ALL | Layout version, 200 = v2.00 |
| 10 | `TR-TRADE-ID` | X(20) |  | 6 | 20 | ORD | Estate-wide trade reference, e.g. WC20260316ORD0000417 |
| 10 | `TR-ORIG-TRADE-ID` | X(20) |  | 26 | 20 | TRD | For cancels/corrections: trade being reversed; spaces otherwise |
| 10 | `TR-REVERSAL-IND` | X(1) |  | 46 | 1 | TRD | N=normal, C=cancel, R=rebill/correction, B=buy-in |
| 10 | `TR-BUS-DATE` | 9(8) |  | 47 | 8 | ALL | Business date YYYYMMDD of the last stage update |
| 10 | `TR-ORIGIN-RUN-ID` | X(16) |  | 55 | 16 | ORD | Run ID of the job/transaction that created the record |
| 10 | `TR-CURR-STAGE` | X(3) |  | 71 | 3 | ALL | ORD TRD STL POS CSH GLX FEE ADV REC |
| 10 | `TR-CURR-STATUS` | X(2) |  | 74 | 2 | ALL | See status table in section 4 |
| 10 | `TR-LAST-UPD-TS` | X(26) |  | 76 | 26 | ALL | DB2 timestamp YYYY-MM-DD-HH.MM.SS.NNNNNN |
| 10 | `TR-UPD-SEQ` | S9(9) | COMP | 102 | 4 | ALL | Optimistic-lock sequence, +1 per stage write |
| 10 | `TR-CORREL-ID` | X(36) |  | 106 | 36 | ORD | UUID shared with Java events (Artemis message header WC-CORREL-ID) |
| 05 | `TR-ORD-SECTION` |  |  | 142 | 184 | ORD | Order capture, KYC/AML and suitability |
| 10 | `TR-ORDER-ID` | X(16) |  | 142 | 16 | ORD | ORD order number |
| 10 | `TR-ORDER-DATE` | 9(8) |  | 158 | 8 | ORD | Order entry date |
| 10 | `TR-ORDER-TIME` | 9(9) |  | 166 | 9 | ORD | HHMMSSmmm Eastern Time |
| 10 | `TR-CHANNEL` | X(2) |  | 175 | 2 | ORD | AP=advisor portal, CI=CICS, FX=FIX, BK=block/model |
| 10 | `TR-ACCOUNT-NO` | X(10) |  | 177 | 10 | ORD | CLI account number |
| 10 | `TR-CLIENT-ID` | X(10) |  | 187 | 10 | ORD | CLI client id |
| 10 | `TR-HOUSEHOLD-ID` | X(10) |  | 197 | 10 | ORD | CLI household id (fee breakpoints, concentration) |
| 10 | `TR-ACCT-TYPE` | X(2) |  | 207 | 2 | ORD | CA=cash, MG=margin, IR=IRA, AD=advisory |
| 10 | `TR-SIDE` | X(2) |  | 209 | 2 | ORD | B, S, SS (short), BC (buy to cover) |
| 10 | `TR-SECURITY-ID` | X(12) |  | 211 | 12 | ORD | REF internal security id |
| 10 | `TR-CUSIP` | X(9) |  | 223 | 9 | ORD | CUSIP incl. check digit |
| 10 | `TR-SYMBOL` | X(10) |  | 232 | 10 | ORD | Ticker |
| 10 | `TR-ASSET-CLASS` | X(2) |  | 242 | 2 | ORD | EQ, CB (corp bond), TS (treasury), MF, ET (ETF) |
| 10 | `TR-PRICE-MULT` | S9(5)V9(4) | COMP-3 | 244 | 5 | ORD | 1 for equities, 0.01 for bonds quoted % of par |
| 10 | `TR-ORDER-TYPE` | X(2) |  | 249 | 2 | ORD | MK, LM, ST, SL |
| 10 | `TR-LIMIT-PRICE` | S9(9)V9(6) | COMP-3 | 251 | 8 | ORD | Limit/stop price |
| 10 | `TR-TIF` | X(3) |  | 259 | 3 | ORD | DAY, GTC, IOC, FOK |
| 10 | `TR-ORDER-QTY` | S9(13)V9(4) | COMP-3 | 262 | 9 | ORD | Shares or face amount |
| 10 | `TR-SOLICITED-IND` | X(1) |  | 271 | 1 | ORD | S=solicited, U=unsolicited |
| 10 | `TR-DISCRETION-IND` | X(1) |  | 272 | 1 | ORD | Y if advisor discretion used |
| 10 | `TR-CAPACITY` | X(1) |  | 273 | 1 | ORD | A=agency, P=principal, R=riskless principal |
| 10 | `TR-AML-RESULT` | X(2) |  | 274 | 2 | ORD | CL=clear, RV=review, BL=blocked (CLI SP result) |
| 10 | `TR-SUIT-RESULT` | X(2) |  | 276 | 2 | ORD | PA=pass, WA=warn-acknowledged, OV=supervisor override, FA=fail |
| 10 | `TR-SUIT-HIT-CNT` | S9(4) | COMP | 278 | 2 | ORD | Number of rule hits |
| 10 | `TR-SUIT-HIT` |  | OCCURS 5 TIMES | 280 | 40 | ORD | Rule hits, e.g. ORD-BR-031 |
| 15 | `TR-SUIT-RULE` | X(8) |  | 280 | 8 | ORD | Rule id e.g. ORDBR031 |
| 10 | `TR-CONC-PCT-POST` | S9(3)V9(4) | COMP-3 | 320 | 4 | ORD | Post-trade issuer concentration % |
| 10 | `TR-APPROVER-ID` | X(8) |  | 324 | 8 | ORD | Supervisor RACF id for overrides |
| 10 | `TR-APPROVAL-TS` | X(26) |  | 332 | 26 | ORD | Approval timestamp |
| 05 | `TR-TRD-SECTION` |  |  | 358 | 151 | TRD | Executions, average price, charges, advisor split, confirm |
| 10 | `TR-TRADE-DATE` | 9(8) |  | 358 | 8 | TRD | Trade date |
| 10 | `TR-EXEC-CNT` | S9(4) | COMP | 366 | 2 | TRD | Number of fills (max 10; >10 rolled up by venue) |
| 10 | `TR-EXEC` |  | OCCURS 10 TIMES | 368 | 460 | TRD | Fills |
| 15 | `TR-EXEC-ID` | X(16) |  | 368 | 16 | TRD | Execution id |
| 15 | `TR-EXEC-QTY` | S9(13)V9(4) | COMP-3 | 384 | 9 | TRD | Fill quantity |
| 15 | `TR-EXEC-PRICE` | S9(9)V9(6) | COMP-3 | 393 | 8 | TRD | Fill price |
| 15 | `TR-EXEC-TIME` | 9(9) |  | 401 | 9 | TRD | HHMMSSmmm |
| 15 | `TR-EXEC-MIC` | X(4) |  | 410 | 4 | TRD | Venue MIC, e.g. XNYS |
| 10 | `TR-FILLED-QTY` | S9(13)V9(4) | COMP-3 | 828 | 9 | TRD | Sum of fills |
| 10 | `TR-AVG-PRICE` | S9(9)V9(6) | COMP-3 | 837 | 8 | TRD | Volume-weighted average price, 6dp internal, 4dp on confirm |
| 10 | `TR-PRINCIPAL` | S9(13)V99 | COMP-3 | 845 | 8 | TRD | Qty x avg price x multiplier, half-up to cent |
| 10 | `TR-ACCRUED-INT` | S9(11)V99 | COMP-3 | 853 | 7 | TRD | Bonds only, from REF day-count |
| 10 | `TR-COMMISSION` | S9(9)V99 | COMP-3 | 860 | 6 | TRD | FEE schedule result |
| 10 | `TR-SEC-FEE` | S9(7)V99 | COMP-3 | 866 | 5 | TRD | Section 31 fee (sells) |
| 10 | `TR-TAF-FEE` | S9(7)V99 | COMP-3 | 871 | 5 | TRD | FINRA TAF (sells) |
| 10 | `TR-OTHER-FEE` | S9(7)V99 | COMP-3 | 876 | 5 | TRD | Handling/postage fee |
| 10 | `TR-NET-AMOUNT` | S9(13)V99 | COMP-3 | 881 | 8 | TRD | Buy: principal+AI+charges; sell: principal+AI-charges |
| 10 | `TR-CONFIRM-NO` | X(12) |  | 889 | 12 | TRD | Rule 10b-10 confirm number |
| 10 | `TR-CONFIRM-STATUS` | X(1) |  | 901 | 1 | TRD | P=pending, G=generated, S=sent, C=cancel-confirm |
| 10 | `TR-ADV-SPLIT-CNT` | S9(4) | COMP | 902 | 2 | TRD | Advisor split legs (max 4) |
| 10 | `TR-ADV-SPLIT` |  | OCCURS 4 TIMES | 904 | 76 | TRD | Advisor attribution |
| 15 | `TR-ADV-ID` | X(8) |  | 904 | 8 | TRD | ADV advisor id |
| 15 | `TR-ADV-ROLE` | X(1) |  | 912 | 1 | TRD | P=primary, S=secondary, T=team pool |
| 15 | `TR-ADV-SPLIT-PCT` | S9(3)V9(4) | COMP-3 | 913 | 4 | TRD | Split %, legs sum to 100.0000 |
| 15 | `TR-ADV-CREDIT-AMT` | S9(9)V99 | COMP-3 | 917 | 6 | TRD | Production credit; residual cent to primary |
| 05 | `TR-STL-SECTION` |  |  | 980 | 76 | STL | Settlement instruction and status |
| 10 | `TR-SETTLE-DATE` | 9(8) |  | 980 | 8 | STL | Contractual settle date (T+1 business days, NYSE calendar) |
| 10 | `TR-SETTLE-METHOD` | X(4) |  | 988 | 4 | STL | CNS, DVP, RVP, BOOK, FED |
| 10 | `TR-SSI-ID` | X(12) |  | 992 | 12 | STL | Standing settlement instruction |
| 10 | `TR-DTC-PART` | X(4) |  | 1004 | 4 | STL | DTC participant number (synthetic) |
| 10 | `TR-CONTRA-ID` | X(8) |  | 1008 | 8 | STL | Contra party / clearing broker |
| 10 | `TR-STL-INSTR-ID` | X(16) |  | 1016 | 16 | STL | Instruction id |
| 10 | `TR-STL-STATUS` | X(2) |  | 1032 | 2 | STL | PE, ST, FL (failed), BI (bought-in), CX |
| 10 | `TR-ACT-SETTLE-DATE` | 9(8) |  | 1034 | 8 | STL | Actual settlement date |
| 10 | `TR-FAIL-AGE` | S9(3) | COMP-3 | 1042 | 2 | STL | Business days failed |
| 10 | `TR-FAIL-REASON` | X(4) |  | 1044 | 4 | STL | INSF (no securities), RSTR (restricted), CASH, SSIM (SSI mismatch) |
| 10 | `TR-CLOSEOUT-DEADLINE` | 9(8) |  | 1048 | 8 | STL | Reg SHO 204 close-out date |
| 05 | `TR-POS-SECTION` |  |  | 1056 | 72 | POS | Position and tax-lot effects |
| 10 | `TR-LOT-ACTION` | X(1) |  | 1056 | 1 | POS | O=open lot, R=relieve, I=reinstate (reversal) |
| 10 | `TR-LOT-METHOD` | X(4) |  | 1057 | 4 | POS | FIFO, LIFO, HIFO, SPEC, AVGC |
| 10 | `TR-LOT-ID` | X(16) |  | 1061 | 16 | POS | Opened lot id or first relieved lot |
| 10 | `TR-LOTS-RELIEVED` | S9(4) | COMP | 1077 | 2 | POS | Count of lots relieved |
| 10 | `TR-COST-BASIS` | S9(13)V99 | COMP-3 | 1079 | 8 | POS | Opened basis or relieved basis |
| 10 | `TR-BASIS-PER-UNIT` | S9(9)V9(6) | COMP-3 | 1087 | 8 | POS | Basis per share/unit |
| 10 | `TR-RGL-ST` | S9(13)V99 | COMP-3 | 1095 | 8 | POS | Realized short-term gain/loss |
| 10 | `TR-RGL-LT` | S9(13)V99 | COMP-3 | 1103 | 8 | POS | Realized long-term gain/loss |
| 10 | `TR-WASH-DISALLOWED` | S9(11)V99 | COMP-3 | 1111 | 7 | POS | Wash-sale disallowed loss |
| 10 | `TR-COVERED-IND` | X(1) |  | 1118 | 1 | POS | C=covered, N=noncovered (1099-B box 5) |
| 10 | `TR-POS-QTY-AFTER` | S9(13)V9(4) | COMP-3 | 1119 | 9 | POS | Settled+pending position after trade |
| 05 | `TR-CSH-SECTION` |  |  | 1128 | 57 | CSH | Cash movement |
| 10 | `TR-CASH-MOVE-ID` | X(16) |  | 1128 | 16 | CSH | Cash movement id |
| 10 | `TR-CASH-BUCKET` | X(1) |  | 1144 | 1 | CSH | C=cash, M=margin, S=sweep, T=short |
| 10 | `TR-CASH-MOVE-AMT` | S9(13)V99 | COMP-3 | 1145 | 8 | CSH | Signed: negative = debit to client |
| 10 | `TR-SWEEP-REDEEM` | S9(13)V99 | COMP-3 | 1153 | 8 | CSH | Amount redeemed from sweep to fund trade |
| 10 | `TR-CASH-BAL-AFTER` | S9(13)V99 | COMP-3 | 1161 | 8 | CSH | Client cash/sweep balance after |
| 10 | `TR-MARGIN-DEBIT-AFTER` | S9(13)V99 | COMP-3 | 1169 | 8 | CSH | Margin debit after |
| 10 | `TR-CASH-VALUE-DATE` | 9(8) |  | 1177 | 8 | CSH | Value date of movement |
| 05 | `TR-GLX-SECTION` |  |  | 1185 | 69 | GLX | General-ledger postings |
| 10 | `TR-JE-BATCH-ID` | X(16) |  | 1185 | 16 | GLX | Journal batch |
| 10 | `TR-JE-POST-DATE` | 9(8) |  | 1201 | 8 | GLX | Posting date |
| 10 | `TR-JE-CNT` | S9(4) | COMP | 1209 | 2 | GLX | Journal lines (max 8) |
| 10 | `TR-JE-LINE` |  | OCCURS 8 TIMES | 1211 | 200 | GLX | Journal lines |
| 15 | `TR-JE-GL-ACCT` | X(10) |  | 1211 | 10 | GLX | Chart-of-accounts number, e.g. 1200-00 |
| 15 | `TR-JE-DRCR` | X(1) |  | 1221 | 1 | GLX | D or C |
| 15 | `TR-JE-AMOUNT` | S9(13)V99 | COMP-3 | 1222 | 8 | GLX | Unsigned amount |
| 15 | `TR-JE-COST-CTR` | X(6) |  | 1230 | 6 | GLX | Cost centre (branch) |
| 10 | `TR-JE-DR-TOTAL` | S9(15)V99 | COMP-3 | 1411 | 9 | GLX | Must equal TR-JE-CR-TOTAL |
| 10 | `TR-JE-CR-TOTAL` | S9(15)V99 | COMP-3 | 1420 | 9 | GLX |  |
| 05 | `TR-FEE-ADV-SECTION` |  |  | 1429 | 42 | FEE/ADV | Fees and advisor payout |
| 10 | `TR-FEE-SCHED-ID` | X(8) |  | 1429 | 8 | FEE | Commission/fee schedule applied |
| 10 | `TR-FEE-WAIVER-CD` | X(2) |  | 1437 | 2 | FEE | Waiver/discount reason |
| 10 | `TR-FEE-DISCOUNT-AMT` | S9(9)V99 | COMP-3 | 1439 | 6 | FEE | Discount applied to commission |
| 10 | `TR-PAYOUT-CNT` | S9(4) | COMP | 1445 | 2 | ADV | Payout legs |
| 10 | `TR-PAYOUT` |  | OCCURS 4 TIMES | 1447 | 96 | ADV | Payout legs |
| 15 | `TR-PAY-ADV-ID` | X(8) |  | 1447 | 8 | ADV | Advisor |
| 15 | `TR-PAY-GRID-RATE` | S9(1)V9(4) | COMP-3 | 1455 | 3 | ADV | Grid rate e.g. 0.4000 |
| 15 | `TR-PAY-AMT` | S9(9)V99 | COMP-3 | 1458 | 6 | ADV | Payout (negative for clawback) |
| 15 | `TR-PAY-PERIOD` | 9(6) |  | 1464 | 6 | ADV | Comp period YYYYMM |
| 15 | `TR-PAY-CLAWBACK-IND` | X(1) |  | 1470 | 1 | ADV | Y if clawback leg |
| 05 | `TR-REC-SECTION` |  |  | 1543 | 50 | REC | Reconciliation close-out |
| 10 | `TR-REC-RUN-ID` | X(16) |  | 1543 | 16 | REC | Reconciliation run |
| 10 | `TR-REC-STATUS` | X(2) |  | 1559 | 2 | REC | MT=matched, BR=break, FC=force-closed, CL=closed |
| 10 | `TR-REC-BREAK-ID` | X(16) |  | 1561 | 16 | REC | Break id if any |
| 10 | `TR-REC-BREAK-AMT` | S9(13)V99 | COMP-3 | 1577 | 8 | REC | Break amount |
| 10 | `TR-REC-CLOSE-DATE` | 9(8) |  | 1585 | 8 | REC | Lifecycle closed date |
| 05 | `TR-AUDIT-TRAIL` |  | OCCURS 12 TIMES | 1593 | 1008 | ALL | One stamp per stage write (wraps at 12, oldest moved to history table) |
| 10 | `TR-AUD-STAGE` | X(3) |  | 1593 | 3 | ALL | Stage code |
| 10 | `TR-AUD-STATUS` | X(2) |  | 1596 | 2 | ALL | Status set |
| 10 | `TR-AUD-TS` | X(26) |  | 1598 | 26 | ALL | Timestamp |
| 10 | `TR-AUD-BUS-DATE` | 9(8) |  | 1624 | 8 | ALL | Business date |
| 10 | `TR-AUD-RUN-ID` | X(16) |  | 1632 | 16 | ALL | Run id |
| 10 | `TR-AUD-JOB` | X(8) |  | 1648 | 8 | ALL | JCL job or CICS transaction |
| 10 | `TR-AUD-PGM` | X(8) |  | 1656 | 8 | ALL | Program |
| 10 | `TR-AUD-CTL-CNT` | S9(9) | COMP | 1664 | 4 | ALL | Control count of the run |
| 10 | `TR-AUD-CTL-AMT` | S9(15)V99 | COMP-3 | 1668 | 9 | ALL | Control amount of the run |
| 05 | `FILLER` | X(400) |  | 2601 | 400 | — | Reserved for layout growth |
