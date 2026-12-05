#!/usr/bin/env python3
"""Generates the WCTRDREC common trade record copybook + markdown layout table with computed offsets.
TerraFortuna Technologies Pvt. Ltd. - Apache-2.0 - illustrative layout."""
import re, math
# (level, name, pic, usage, stage, description, occurs)
F = []
def g(lvl, name, stage='', desc='', occurs=None): F.append((lvl, name, None, None, stage, desc, occurs))
def f(lvl, name, pic, usage='', stage='', desc=''): F.append((lvl, name, pic, usage, stage, desc, None))

g(5,'TR-HEADER','ALL','Record header and control (written by ORD, maintained by every stage)')
f(10,'TR-REC-TYPE','X(2)','','ALL',"Constant 'TR'")
f(10,'TR-LAYOUT-VER','9(3)','','ALL','Layout version, 200 = v2.00')
f(10,'TR-TRADE-ID','X(20)','','ORD','Estate-wide trade reference, e.g. WC20260316ORD0000417')
f(10,'TR-ORIG-TRADE-ID','X(20)','','TRD','For cancels/corrections: trade being reversed; spaces otherwise')
f(10,'TR-REVERSAL-IND','X(1)','','TRD','N=normal, C=cancel, R=rebill/correction, B=buy-in')
f(10,'TR-BUS-DATE','9(8)','','ALL','Business date YYYYMMDD of the last stage update')
f(10,'TR-ORIGIN-RUN-ID','X(16)','','ORD','Run ID of the job/transaction that created the record')
f(10,'TR-CURR-STAGE','X(3)','','ALL','ORD TRD STL POS CSH GLX FEE ADV REC')
f(10,'TR-CURR-STATUS','X(2)','','ALL','See status table in section 4')
f(10,'TR-LAST-UPD-TS','X(26)','','ALL','DB2 timestamp YYYY-MM-DD-HH.MM.SS.NNNNNN')
f(10,'TR-UPD-SEQ','S9(9)','COMP','ALL','Optimistic-lock sequence, +1 per stage write')
f(10,'TR-CORREL-ID','X(36)','','ORD','UUID shared with Java events (Artemis message header WC-CORREL-ID)')
g(5,'TR-ORD-SECTION','ORD','Order capture, KYC/AML and suitability')
f(10,'TR-ORDER-ID','X(16)','','ORD','ORD order number')
f(10,'TR-ORDER-DATE','9(8)','','ORD','Order entry date')
f(10,'TR-ORDER-TIME','9(9)','','ORD','HHMMSSmmm Eastern Time')
f(10,'TR-CHANNEL','X(2)','','ORD','AP=advisor portal, CI=CICS, FX=FIX, BK=block/model')
f(10,'TR-ACCOUNT-NO','X(10)','','ORD','CLI account number')
f(10,'TR-CLIENT-ID','X(10)','','ORD','CLI client id')
f(10,'TR-HOUSEHOLD-ID','X(10)','','ORD','CLI household id (fee breakpoints, concentration)')
f(10,'TR-ACCT-TYPE','X(2)','','ORD','CA=cash, MG=margin, IR=IRA, AD=advisory')
f(10,'TR-SIDE','X(2)','','ORD','B, S, SS (short), BC (buy to cover)')
f(10,'TR-SECURITY-ID','X(12)','','ORD','REF internal security id')
f(10,'TR-CUSIP','X(9)','','ORD','CUSIP incl. check digit')
f(10,'TR-SYMBOL','X(10)','','ORD','Ticker')
f(10,'TR-ASSET-CLASS','X(2)','','ORD','EQ, CB (corp bond), TS (treasury), MF, ET (ETF)')
f(10,'TR-PRICE-MULT','S9(5)V9(4)','COMP-3','ORD','1 for equities, 0.01 for bonds quoted % of par')
f(10,'TR-ORDER-TYPE','X(2)','','ORD','MK, LM, ST, SL')
f(10,'TR-LIMIT-PRICE','S9(9)V9(6)','COMP-3','ORD','Limit/stop price')
f(10,'TR-TIF','X(3)','','ORD','DAY, GTC, IOC, FOK')
f(10,'TR-ORDER-QTY','S9(13)V9(4)','COMP-3','ORD','Shares or face amount')
f(10,'TR-SOLICITED-IND','X(1)','','ORD','S=solicited, U=unsolicited')
f(10,'TR-DISCRETION-IND','X(1)','','ORD','Y if advisor discretion used')
f(10,'TR-CAPACITY','X(1)','','ORD','A=agency, P=principal, R=riskless principal')
f(10,'TR-AML-RESULT','X(2)','','ORD','CL=clear, RV=review, BL=blocked (CLI SP result)')
f(10,'TR-SUIT-RESULT','X(2)','','ORD','PA=pass, WA=warn-acknowledged, OV=supervisor override, FA=fail')
f(10,'TR-SUIT-HIT-CNT','S9(4)','COMP','ORD','Number of rule hits')
g(10,'TR-SUIT-HIT','ORD','Rule hits, e.g. ORD-BR-031','OCCURS 5 TIMES')
f(15,'TR-SUIT-RULE','X(8)','','ORD','Rule id e.g. ORDBR031')
f(10,'TR-CONC-PCT-POST','S9(3)V9(4)','COMP-3','ORD','Post-trade issuer concentration %')
f(10,'TR-APPROVER-ID','X(8)','','ORD','Supervisor RACF id for overrides')
f(10,'TR-APPROVAL-TS','X(26)','','ORD','Approval timestamp')
g(5,'TR-TRD-SECTION','TRD','Executions, average price, charges, advisor split, confirm')
f(10,'TR-TRADE-DATE','9(8)','','TRD','Trade date')
f(10,'TR-EXEC-CNT','S9(4)','COMP','TRD','Number of fills (max 10; >10 rolled up by venue)')
g(10,'TR-EXEC','TRD','Fills','OCCURS 10 TIMES')
f(15,'TR-EXEC-ID','X(16)','','TRD','Execution id')
f(15,'TR-EXEC-QTY','S9(13)V9(4)','COMP-3','TRD','Fill quantity')
f(15,'TR-EXEC-PRICE','S9(9)V9(6)','COMP-3','TRD','Fill price')
f(15,'TR-EXEC-TIME','9(9)','','TRD','HHMMSSmmm')
f(15,'TR-EXEC-MIC','X(4)','','TRD','Venue MIC, e.g. XNYS')
f(10,'TR-FILLED-QTY','S9(13)V9(4)','COMP-3','TRD','Sum of fills')
f(10,'TR-AVG-PRICE','S9(9)V9(6)','COMP-3','TRD','Volume-weighted average price, 6dp internal, 4dp on confirm')
f(10,'TR-PRINCIPAL','S9(13)V99','COMP-3','TRD','Qty x avg price x multiplier, half-up to cent')
f(10,'TR-ACCRUED-INT','S9(11)V99','COMP-3','TRD','Bonds only, from REF day-count')
f(10,'TR-COMMISSION','S9(9)V99','COMP-3','TRD','FEE schedule result')
f(10,'TR-SEC-FEE','S9(7)V99','COMP-3','TRD','Section 31 fee (sells)')
f(10,'TR-TAF-FEE','S9(7)V99','COMP-3','TRD','FINRA TAF (sells)')
f(10,'TR-OTHER-FEE','S9(7)V99','COMP-3','TRD','Handling/postage fee')
f(10,'TR-NET-AMOUNT','S9(13)V99','COMP-3','TRD','Buy: principal+AI+charges; sell: principal+AI-charges')
f(10,'TR-CONFIRM-NO','X(12)','','TRD','Rule 10b-10 confirm number')
f(10,'TR-CONFIRM-STATUS','X(1)','','TRD','P=pending, G=generated, S=sent, C=cancel-confirm')
f(10,'TR-ADV-SPLIT-CNT','S9(4)','COMP','TRD','Advisor split legs (max 4)')
g(10,'TR-ADV-SPLIT','TRD','Advisor attribution','OCCURS 4 TIMES')
f(15,'TR-ADV-ID','X(8)','','TRD','ADV advisor id')
f(15,'TR-ADV-ROLE','X(1)','','TRD','P=primary, S=secondary, T=team pool')
f(15,'TR-ADV-SPLIT-PCT','S9(3)V9(4)','COMP-3','TRD','Split %, legs sum to 100.0000')
f(15,'TR-ADV-CREDIT-AMT','S9(9)V99','COMP-3','TRD','Production credit; residual cent to primary')
g(5,'TR-STL-SECTION','STL','Settlement instruction and status')
f(10,'TR-SETTLE-DATE','9(8)','','STL','Contractual settle date (T+1 business days, NYSE calendar)')
f(10,'TR-SETTLE-METHOD','X(4)','','STL','CNS, DVP, RVP, BOOK, FED')
f(10,'TR-SSI-ID','X(12)','','STL','Standing settlement instruction')
f(10,'TR-DTC-PART','X(4)','','STL','DTC participant number (synthetic)')
f(10,'TR-CONTRA-ID','X(8)','','STL','Contra party / clearing broker')
f(10,'TR-STL-INSTR-ID','X(16)','','STL','Instruction id')
f(10,'TR-STL-STATUS','X(2)','','STL','PE, ST, FL (failed), BI (bought-in), CX')
f(10,'TR-ACT-SETTLE-DATE','9(8)','','STL','Actual settlement date')
f(10,'TR-FAIL-AGE','S9(3)','COMP-3','STL','Business days failed')
f(10,'TR-FAIL-REASON','X(4)','','STL','INSF (no securities), RSTR (restricted), CASH, SSIM (SSI mismatch)')
f(10,'TR-CLOSEOUT-DEADLINE','9(8)','','STL','Reg SHO 204 close-out date')
g(5,'TR-POS-SECTION','POS','Position and tax-lot effects')
f(10,'TR-LOT-ACTION','X(1)','','POS','O=open lot, R=relieve, I=reinstate (reversal)')
f(10,'TR-LOT-METHOD','X(4)','','POS','FIFO, LIFO, HIFO, SPEC, AVGC')
f(10,'TR-LOT-ID','X(16)','','POS','Opened lot id or first relieved lot')
f(10,'TR-LOTS-RELIEVED','S9(4)','COMP','POS','Count of lots relieved')
f(10,'TR-COST-BASIS','S9(13)V99','COMP-3','POS','Opened basis or relieved basis')
f(10,'TR-BASIS-PER-UNIT','S9(9)V9(6)','COMP-3','POS','Basis per share/unit')
f(10,'TR-RGL-ST','S9(13)V99','COMP-3','POS','Realized short-term gain/loss')
f(10,'TR-RGL-LT','S9(13)V99','COMP-3','POS','Realized long-term gain/loss')
f(10,'TR-WASH-DISALLOWED','S9(11)V99','COMP-3','POS','Wash-sale disallowed loss')
f(10,'TR-COVERED-IND','X(1)','','POS','C=covered, N=noncovered (1099-B box 5)')
f(10,'TR-POS-QTY-AFTER','S9(13)V9(4)','COMP-3','POS','Settled+pending position after trade')
g(5,'TR-CSH-SECTION','CSH','Cash movement')
f(10,'TR-CASH-MOVE-ID','X(16)','','CSH','Cash movement id')
f(10,'TR-CASH-BUCKET','X(1)','','CSH','C=cash, M=margin, S=sweep, T=short')
f(10,'TR-CASH-MOVE-AMT','S9(13)V99','COMP-3','CSH','Signed: negative = debit to client')
f(10,'TR-SWEEP-REDEEM','S9(13)V99','COMP-3','CSH','Amount redeemed from sweep to fund trade')
f(10,'TR-CASH-BAL-AFTER','S9(13)V99','COMP-3','CSH','Client cash/sweep balance after')
f(10,'TR-MARGIN-DEBIT-AFTER','S9(13)V99','COMP-3','CSH','Margin debit after')
f(10,'TR-CASH-VALUE-DATE','9(8)','','CSH','Value date of movement')
g(5,'TR-GLX-SECTION','GLX','General-ledger postings')
f(10,'TR-JE-BATCH-ID','X(16)','','GLX','Journal batch')
f(10,'TR-JE-POST-DATE','9(8)','','GLX','Posting date')
f(10,'TR-JE-CNT','S9(4)','COMP','GLX','Journal lines (max 8)')
g(10,'TR-JE-LINE','GLX','Journal lines','OCCURS 8 TIMES')
f(15,'TR-JE-GL-ACCT','X(10)','','GLX','Chart-of-accounts number, e.g. 1200-00')
f(15,'TR-JE-DRCR','X(1)','','GLX','D or C')
f(15,'TR-JE-AMOUNT','S9(13)V99','COMP-3','GLX','Unsigned amount')
f(15,'TR-JE-COST-CTR','X(6)','','GLX','Cost centre (branch)')
f(10,'TR-JE-DR-TOTAL','S9(15)V99','COMP-3','GLX','Must equal TR-JE-CR-TOTAL')
f(10,'TR-JE-CR-TOTAL','S9(15)V99','COMP-3','GLX','')
g(5,'TR-FEE-ADV-SECTION','FEE/ADV','Fees and advisor payout')
f(10,'TR-FEE-SCHED-ID','X(8)','','FEE','Commission/fee schedule applied')
f(10,'TR-FEE-WAIVER-CD','X(2)','','FEE','Waiver/discount reason')
f(10,'TR-FEE-DISCOUNT-AMT','S9(9)V99','COMP-3','FEE','Discount applied to commission')
f(10,'TR-PAYOUT-CNT','S9(4)','COMP','ADV','Payout legs')
g(10,'TR-PAYOUT','ADV','Payout legs','OCCURS 4 TIMES')
f(15,'TR-PAY-ADV-ID','X(8)','','ADV','Advisor')
f(15,'TR-PAY-GRID-RATE','S9(1)V9(4)','COMP-3','ADV','Grid rate e.g. 0.4000')
f(15,'TR-PAY-AMT','S9(9)V99','COMP-3','ADV','Payout (negative for clawback)')
f(15,'TR-PAY-PERIOD','9(6)','','ADV','Comp period YYYYMM')
f(15,'TR-PAY-CLAWBACK-IND','X(1)','','ADV','Y if clawback leg')
g(5,'TR-REC-SECTION','REC','Reconciliation close-out')
f(10,'TR-REC-RUN-ID','X(16)','','REC','Reconciliation run')
f(10,'TR-REC-STATUS','X(2)','','REC','MT=matched, BR=break, FC=force-closed, CL=closed')
f(10,'TR-REC-BREAK-ID','X(16)','','REC','Break id if any')
f(10,'TR-REC-BREAK-AMT','S9(13)V99','COMP-3','REC','Break amount')
f(10,'TR-REC-CLOSE-DATE','9(8)','','REC','Lifecycle closed date')
g(5,'TR-AUDIT-TRAIL','ALL','One stamp per stage write (wraps at 12, oldest moved to history table)','OCCURS 12 TIMES')
f(10,'TR-AUD-STAGE','X(3)','','ALL','Stage code')
f(10,'TR-AUD-STATUS','X(2)','','ALL','Status set')
f(10,'TR-AUD-TS','X(26)','','ALL','Timestamp')
f(10,'TR-AUD-BUS-DATE','9(8)','','ALL','Business date')
f(10,'TR-AUD-RUN-ID','X(16)','','ALL','Run id')
f(10,'TR-AUD-JOB','X(8)','','ALL','JCL job or CICS transaction')
f(10,'TR-AUD-PGM','X(8)','','ALL','Program')
f(10,'TR-AUD-CTL-CNT','S9(9)','COMP','ALL','Control count of the run')
f(10,'TR-AUD-CTL-AMT','S9(15)V99','COMP-3','ALL','Control amount of the run')

def digits(pic):
    n = 0
    # v2.0.1 fix (errata E-01): count both repeated 9(n)/X(n) and bare 9s (e.g. V99)
    for m in re.finditer(r'(9|X)(?:\((\d+)\))?', pic.replace('S','').replace('V','')):
        n += int(m.group(2)) if m.group(2) else 1
    return n
def length(pic, usage):
    if pic.startswith('X'): return digits(pic)
    d = digits(pic)
    if usage == 'COMP-3': return d//2 + 1
    if usage == 'COMP': return 2 if d <= 4 else 4 if d <= 9 else 8
    return d

LRECL = 3000
# compute offsets handling group OCCURS (one level of nesting)
rows = []; off = 1
i = 0
def group_len(start, lvl):
    tot = 0; j = start + 1
    while j < len(F) and F[j][0] > lvl:
        l, n, p, u, *_ = F[j]
        if p: tot += length(p, u)
        j += 1
    return tot, j
while i < len(F):
    lvl, name, pic, usage, stage, desc, occ = F[i]
    if pic is None:
        gl, end = group_len(i, lvl)
        times = int(re.search(r'\d+', occ).group()) if occ else 1
        rows.append((lvl, name, '', occ or '', off, gl*times, stage, desc))
        if occ:
            o2 = off
            for j in range(i+1, end):
                l, n, p, u, s, dsc, _ = F[j]
                ln = length(p, u)
                rows.append((l, n, p, u, o2, ln, s, dsc + f' (occurrence 1 of {times})' if False else dsc))
                o2 += ln
            off += gl*times; i = end; continue
        i += 1; continue
    ln = length(pic, usage)
    rows.append((lvl, name, pic, usage, off, ln, stage, desc)); off += ln; i += 1
used = off - 1
filler = LRECL - used
assert filler > 0, used

with open('copybooks/WCTRDREC.cpy','w') as c:
    c.write('      *================================================================*\n')
    c.write('      * WCTRDREC - WEALTHCORE COMMON TRADE RECORD  LAYOUT VERSION 200  *\n')
    c.write('      * SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD.        *\n')
    c.write('      * LICENSED UNDER THE APACHE LICENSE 2.0. ILLUSTRATIVE LAYOUT.   *\n')
    c.write(f'      * FIXED LRECL {LRECL}. USED BYTES {used}. AUGMENTED BY STAGES.   *\n')
    c.write('      *================================================================*\n')
    c.write('       01  WC-TRADE-RECORD.\n')
    for lvl, name, pic, usage, offs, ln, stage, desc in rows:
        ind = '       ' + ' '*(4 + (lvl-5)//5*3 if lvl>1 else 0)
        line = f'{ind}{lvl:02d}  {name}'
        if pic:
            pu = f'PIC {pic}' + (f' {usage}' if usage else '')
            line = f'{line:<45}{pu}.'
        elif usage:
            line = f'{line:<45}{usage}.'
        else:
            line += '.'
        c.write(line + '\n')
    c.write(f"           05  FILLER                       PIC X({filler}).\n")
with open('tools/trade-record-layout.md','w') as m:
    m.write('| Lvl | Field | PIC | Usage | Offset | Len | Stage | Description |\n|---|---|---|---|---:|---:|---|---|\n')
    for lvl, name, pic, usage, offs, ln, stage, desc in rows:
        m.write(f'| {lvl:02d} | `{name}` | {pic} | {usage} | {offs} | {ln} | {stage} | {desc} |\n')
    m.write(f'| 05 | `FILLER` | X({filler}) |  | {used+1} | {filler} | — | Reserved for layout growth |\n')
print('used', used, 'filler', filler)
