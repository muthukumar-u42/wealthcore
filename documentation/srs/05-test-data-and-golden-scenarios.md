# Volume 05 — Synthetic Test Data and Golden Scenarios
WealthCore SRS v2.0 · TerraFortuna Technologies Pvt. Ltd. · Apache-2.0 · **All data synthetic**

## 1. Reference data volumes (floors)
| Entity | Volume | Distribution / notes |
|---|---:|---|
| Clients | 5,000 | 82% individual, 10% joint, 5% trust, 3% entity; 4% non-US (W-8BEN); 1.5% missing TIN (backup withholding); 2% AML HIGH; 10 synthetic watch-list hits (3 true matches) |
| Households | ~3,600 | 1–6 accounts each; 120 households over $1M (breakpoint testing) |
| Accounts | 8,000 | 40% cash, 20% margin, 15% IRA, 25% advisory; lot method 85% FIFO, 8% HIFO, 4% LIFO, 3% spec-ID |
| Advisors | 300 | 25 branches, 40 teams, 120 split agreements; T12 spread over all 4 grid tiers (25/35/30/10%); 12 new hires (guarantee grid); 3 retiring (sunset) |
| Securities | 2,000 | 1,200 equities (NYSE 55%, NASDAQ 45%), 200 ETFs (10 leveraged/inverse), 450 corporate bonds (30/360), 100 Treasuries (Act/Act), 50 mutual funds (A-share breakpoints) |
| Trading days | 20 | 2026-03-02 … 2026-03-27, plus month/quarter-end processing on 2026-03-30/31 and BD+1…+3 in April |
| Trades | ~6,000/day (≈ 120,000) | 70% equity, 20% bond, 10% fund; 3% partial fills; 1% cancels; 0.5% fails; 15 block orders/day |
| Corporate actions | 70 | 60 cash dividends, 3 forward splits (incl. 3:2), 1 reverse split 1:10, 1 mixed merger, 1 elective merger with proration, 2 bond calls, 1 spin-off, 1 return of capital |
| Margin | 1,600 margin accounts | 40 calls during the run, 6 liquidations, 5 PDT designations |
| Cash movements | ~800/day | ACH 70%, wires 10%, journals 20%; 5 ACH returns |

## 2. Generator
- `tools/gen_synthetic.py` (to be built), deterministic: `--seed 20260302`. It produces DB2 load files (reference DDL) and PostgreSQL COPY files, VSAM seed files (fixed-length), vendor price files and execution files.
- Prices: geometric Brownian motion per security (μ by sector, σ 15–60% annualised), correlated by sector (ρ = 0.35 intra-sector), rounded to the tick. Bonds: yield path + spread → price via REF-BR-036.
- Names come from synthetic word lists (no real people or companies). Tickers use letters not used by major listed issuers where practical, and every security description ends with "(SYNTHETIC)".
- **Reserved ID ranges for golden data:** clients `CL00002201`, `CL00003001`–`CL00003099`; accounts `AC00003388`, `AC00004417`, `AC00006120`, `AC00009000`–`AC00009099`; advisors `ADV10001`, `ADV10002`; securities TFAC, BLPK, NWND31, QRVX. The generator must not use these.

## 3. Golden scenarios (expected results are recomputed by `tools/golden_calcs.py`)
| GS | Area | Scenario | Expected (key assertions) |
|---|---|---|---|
| GS-01 | ORD→REC | GT-001 end to end | avg 42.172800; principal 52,716.00; comm 127.72; net 52,843.72; S 2026-03-17; lot basis 52,843.72; sweep 7,156.28; journals balanced; payouts 30.65/17.88; status CL |
| GS-02 | REF/TRD | GT-002 accrued interest | 92 days; AI 1,341.67; net 102,966.67; YTM 4.9474% |
| GS-03 | REF | Treasury AI Act/Act | 170.93 |
| GS-04 | REF | ADD-BUS-DAYS across Good Friday | T 2026-04-02 → S 2026-04-06 |
| GS-05 | REF | Price tolerance breach class 3 (+16.2%) | PENDING-REVIEW; PRT uses the prior price |
| GS-06 | TRD | Block allocation residual | 10,012.65 / 7,509.51 / 5,006.34 (residual −0.03 to A) |
| GS-07 | TRD | Share pro-rata | 400 / 333 / 267 |
| GS-08 | TRD | TAF cap | 60,000 sh → 8.30 |
| GS-09 | ORD→REC | GT-002 end to end | basis 101,625.00; payout 87.50 (ADV10002); DVP settled 2026-03-17 |
| GS-10 | CLI/Java | Onboarding via SPs | account opened; IDs assigned by CLI; Java holds no master copy |
| GS-11 | CLI/ORD | Watch-list true match | AML BL; RST-OFAC; order rejected ORD-BR-010 |
| GS-12 | CLI | Margin account, liquid NW 20,000 | rejected 1005 CLI-BR-005 |
| GS-13 | ORD | Risk gap 3 solicited | FA ORD-BR-030 |
| GS-14 | ORD | Override by the same advisor | rejected (SoD-03); by ORD-SUP → OV recorded |
| GS-15 | ORD | 3rd GFV within 12 months | RST-90D for 90 days |
| GS-16 | STL | CNS net | TFAC +350 |
| GS-17 | STL | Settlement roll over a holiday | as GS-04 on the STL path |
| GS-18 | POS | FIFO vs HIFO on GT-003 lots | 15,170.00 (LT 11,007.19 / ST 4,162.81) vs 12,728.50 |
| GS-19 | POS | Wash sale | disallowed 1,000.00; new basis 4,300.00 |
| GS-20 | POS | Premium amortisation first period | 67.78; adjusted basis 101,557.22 |
| GS-21 | CPA | Dividend with backup withholding | 300.00 gross; 72.00 withheld; 228.00 net |
| GS-22 | CPA | 3:2 split CIL | 499 sh; CIL 14.06; gain 4.06 |
| GS-23 | CPA | Election proration | factor 0.571429; 22,285.72 cash; 278 sh; CIL 34.28 |
| GS-24 | CSH | March sweep interest AC00004417 | 13.16 |
| GS-25 | CSH | Margin interest | 387.50 |
| GS-26 | ADV | GT-003 clawback | −67.89, net 0.00 for the trade |
| GS-27 | TRD | Cancel maker = checker | rejected; different checker → CX |
| GS-28 | STL/GLX | GT-003 fail → cancel → buy-in | close-out deadline 2026-03-20; buy-in 95,280.00; error loss 562.78 |
| GS-29 | RSK | Two-asset VaR | 29,070.97 (1-day 99%); 91,930.49 (10-day) |
| GS-30 | Batch | Restart `JTRDAVGP` after commit 7 | outputs identical to an uninterrupted run |
| GS-31 | CSH | Wire maker-checker | same user rejected; > 50,000 needs call-back |
| GS-32 | REC/Java | Shadow comparison (10 calc types) | 0 SHADOW breaks |
| GS-33 | Batch | GDG/backup counts after 20 days | daily 10, weekly 4, monthly 1, yearly 0 |
| GS-34 | Batch | Restore `POS.LOTMAST` to day 12 + forward recovery | lot balances equal the day-12 snapshot, then day-20 values after recovery |
| GS-35 | CUS | Excess margin securities | 30,000 |
| GS-36 | CUS | Reserve formula | deposit 2,700,000 |
| GS-37 | CUS | Stock-record proof day 20 | 0 breaks |
| GS-38 | PRT | TWR / Modified Dietz / IRR | 2.4104% / 2.3645% / 2.3650% |
| GS-39 | PRT | Drift with band 4.00 | trades −62,500.00 / +56,250.00 / +6,250.00 |
| GS-40 | RSK | House call at 34.00 | call 2,400.00 or sell 8,000.00 |
| GS-41 | RSK | 4th day trade in 5 days | PDT designation |
| GS-42 | FEE | Q2 fee 1.25M | 2,617.81 |
| GS-43 | FEE | New-account proration (52 days) | 1,495.89 |
| GS-44 | FEE | Householding | 5,880.00 / 4,620.00; saving 1,500.00 |
| GS-45 | FEE | Significant withdrawal credit | 154.52 |
| GS-46 | RPT | Statement value-change footing | 410,250.00 + 20.71 + 3,190.35 = 413,461.06 |
| GS-47 | GLX | Trial balance after 20 days | Σ Dr = Σ Cr per period and cost centre; suspense 0 |
| GS-48 | GLX | Month-end close March 2026 | checklist complete; accruals reversed 2026-04-01; deferred revenue April 863.01 |
| GS-49 | RPT | Cancelled trade on 1099-B | no entry for GT-003 |
| GS-50 | REC | Break aging | break from 2026-03-03 is 13 BD old on 2026-03-20 → bucket 6–15, escalated |
| GS-51 | ADV | Tier crossing | 7,600.00 |

## 4. Test layers
| Layer | Scope | Tooling |
|---|---|---|
| Unit (COBOL) | Calculation paragraphs/subroutines with rule IDs | GnuCOBOL test driver programs (`*T` suffix), expected-value copybooks generated from `golden-values.json` |
| Unit (Java) | Shadow services | JUnit 5, BigDecimal assertions |
| Contract | 96 SPs | JUnit + Testcontainers + `wc-spbridge` |
| Stream | Full EOD for a business date | `wcrun stream EOD` + assertions on tables/files |
| Reference run | 20 days | `wcrun days 20260302 20260327`; GS-01…GS-51 assertions; inventory report |
| Equivalence | COBOL vs Java | REC `JRECSHDW` (zero tolerance on money) |
