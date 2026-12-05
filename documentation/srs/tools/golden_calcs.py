#!/usr/bin/env python3
"""WealthCore golden-scenario calculator (TerraFortuna Technologies Pvt. Ltd., Apache-2.0).
Recomputes every worked-example number quoted in the SRS volumes. All market data is synthetic."""
from decimal import Decimal as D, ROUND_HALF_UP, ROUND_CEILING, ROUND_HALF_EVEN
from datetime import date
import math, json

C = D('0.01')
def r2(x): return x.quantize(C, ROUND_HALF_UP)
def up2(x): return x.quantize(C, ROUND_CEILING)
def r4(x): return x.quantize(D('0.0001'), ROUND_HALF_UP)
def r6(x): return x.quantize(D('0.000001'), ROUND_HALF_UP)
out = {}

def commission_equity(principal):
    tiers = [(D('25000'), D('0.0030')), (D('25000'), D('0.0020')), (None, D('0.0010'))]
    rem, c = principal, D(0)
    for size, rate in tiers:
        amt = rem if size is None else min(rem, size)
        c += amt * rate; rem -= amt
        if rem <= 0: break
    c = r2(c)
    return max(D('35.00'), min(D('500.00'), c))

SEC31 = D('27.80')      # USD per million, illustrative parameter (REF)
TAF_RATE, TAF_MAX = D('0.000166'), D('8.30')

# ---------- GT-001 equity buy -------------------------------------------
fills = [(500, D('42.15')), (450, D('42.18')), (300, D('42.20'))]
qty = sum(q for q, _ in fills)
gross = sum(q * p for q, p in fills)
avg = gross / qty
principal = r2(qty * avg)
comm = commission_equity(principal)
net = principal + comm
a_split = r2(comm * D('0.60')); b_split = comm - a_split
a_pay = r2(a_split * D('0.40')); b_pay = r2(b_split * D('0.35'))
basis = net; basis_ps = (basis / qty).quantize(D('0.000001'), ROUND_HALF_UP)
cash_before = D('60000.00'); cash_after = cash_before - net
out['GT001'] = dict(qty=qty, fill_values=[str(q*p) for q,p in fills], gross=str(gross), avg=str(avg),
    principal=str(principal), commission=str(comm), net=str(net), advA_credit=str(a_split),
    advB_credit=str(b_split), advA_payout=str(a_pay), advB_payout=str(b_pay), payout_total=str(a_pay+b_pay),
    lot_basis=str(basis), lot_basis_ps=str(basis_ps), cash_before=str(cash_before), cash_after=str(cash_after))

# ---------- GT-002 corporate bond buy, 30/360 ----------------------------
def d30360(d1, d2):
    D1, D2 = min(d1.day, 30), d2.day
    if D1 == 30 and D2 == 31: D2 = 30
    return 360*(d2.year-d1.year) + 30*(d2.month-d1.month) + (D2-D1)
face = D('100000'); cpn = D('0.0525'); px = D('101.375')
days = d30360(date(2025,12,15), date(2026,3,17))
accr = r2(face * cpn * days / 360)
bprin = r2(face * px / 100)
bcomm = D('2.50') * (face/1000)
bnet = bprin + accr + bcomm
# yield to maturity (street, semiannual, 30/360) by bisection
def price_from_yield(y, settle=date(2026,3,17), mat=date(2031,6,15)):
    # coupons Jun15/Dec15
    cds = []
    y_, m_ = mat.year, mat.month
    d = mat
    while d > settle:
        cds.append(d)
        m = d.month - 6; yy = d.year
        if m <= 0: m += 12; yy -= 1
        d = date(yy, m, 15)
    prev = d
    cds.sort()
    E = 180.0
    A = d30360(prev, settle); DSC = E - A
    c = float(cpn)*100/2
    n = len(cds); pv = 0.0
    for k in range(n):
        t = DSC/E + k
        cf = c + (100 if k == n-1 else 0)
        pv += cf / (1 + y/2)**t
    return pv - c*A/E   # clean
lo, hi = 0.0, 0.2
for _ in range(200):
    mid = (lo+hi)/2
    if price_from_yield(mid) > float(px): lo = mid
    else: hi = mid
ytm = round(mid*100, 4)
# tax yield on basis price 101.625 (principal+commission per 100 face) and first-period premium amortisation
lo2, hi2 = 0.0, 0.2
for _ in range(200):
    m2 = (lo2+hi2)/2
    if price_from_yield(m2) > 101.625: lo2 = m2
    else: hi2 = m2
tax_y = m2
fdays = d30360(date(2026,3,17), date(2026,6,15))
qsi = float(face)*float(cpn)/2*fdays/180
inc = 101625.0*tax_y/2*fdays/180
amort = qsi - inc
adj1 = 101625.0 - round(amort,2)
amort2 = 2625.0 - adj1*tax_y/2
out['GT002_TAX'] = dict(tax_yield_pct=round(tax_y*100,4), period_days=fdays, qsi=round(qsi,2), yield_income=round(inc,2), premium_amort=round(amort,2),
    adj_basis_1=round(adj1,2), amort_period2=round(amort2,2), adj_basis_2=round(adj1-round(amort2,2),2), box11_2026=round(round(amort,2)+round(amort2,2),2),
    interest_2026=5250.00, purchased_ai=1341.67)
# Treasury fails charge: max(3% - FF target lower bound 2.25%, 0) on 5,000,000 for 1 day act/360
out['FAILCHG'] = dict(rate_pct=0.75, one_day=str(r2(D('5000000')*D('0.0075')/D(360))))
out['GT002'] = dict(days_30360=days, accrued=str(accr), principal=str(bprin), commission=str(bcomm),
                    net=str(bnet), ytm_pct=ytm)

# Actual/Actual (ICMA) Treasury example: 4.125% UST, coupons Feb15/Aug15, settle 2026-03-17
ust_face = D('50000'); ust_cpn = D('0.04125')
dd = (date(2026,3,17)-date(2026,2,15)).days; per = (date(2026,8,15)-date(2026,2,15)).days
ust_ai = r2(ust_face*ust_cpn/2*D(dd)/D(per))
out['UST'] = dict(days=dd, period_days=per, accrued=str(ust_ai))
# Actual/360 money-market example: 250,000 CD 4.80% 91 days
mm = r2(D('250000')*D('0.048')*D(91)/D(360))
out['ACT360'] = dict(interest=str(mm))

# ---------- GT-003 failed + reversed equity sell ---------------------------
sq, sp = 800, D('118.40')
sprin = r2(sq*sp); scomm = commission_equity(sprin)
sec = up2(sprin*SEC31/D(1000000)); taf = min(TAF_MAX, up2(D(sq)*TAF_RATE))
sproc = sprin - scomm - sec - taf
L1 = dict(q=500, cost=D('48085.00'), acq='2024-02-12')
L2 = dict(q=600, cost=D('62585.00'), acq='2025-11-03')
fifo_cost = L1['cost'] + r2(L2['cost']*D(300)/D(600))
p_l1 = r2(sproc*D(500)/D(800)); p_l2 = sproc - p_l1
lt = p_l1 - L1['cost']; st = p_l2 - r2(L2['cost']*D(300)/D(600))
# HIFO alt: L2 per share 104.308333 > L1 96.17
hifo_cost = L2['cost'] + r2(L1['cost']*D(200)/D(500))
p_h2 = r2(sproc*D(600)/D(800)); p_h1 = sproc - p_h2
hifo_st = p_h2 - L2['cost']; hifo_lt = p_h1 - r2(L1['cost']*D(200)/D(500))
buyin_px = D('119.10'); buyin = r2(sq*buyin_px)
err_loss = buyin - sprin + sec + taf
claw = r2(scomm*D('0.40'))
out['GT003'] = dict(principal=str(sprin), commission=str(scomm), sec_fee=str(sec), taf=str(taf),
    net_proceeds=str(sproc), fifo_cost=str(fifo_cost), fifo_lt_proceeds=str(p_l1), fifo_st_proceeds=str(p_l2),
    fifo_lt_gain=str(lt), fifo_st_gain=str(st), fifo_total=str(lt+st), hifo_cost=str(hifo_cost),
    hifo_st_gain=str(hifo_st), hifo_lt_gain=str(hifo_lt), hifo_total=str(hifo_st+hifo_lt),
    buyin_principal=str(buyin), error_loss=str(err_loss), advA_clawback=str(claw))

# ---------- Block allocation with residual (TRD) ---------------------------
bf = [(300, D('25.01')), (350, D('25.03')), (250, D('25.06'))]
bq = sum(q for q,_ in bf); bg = sum(q*p for q,p in bf); bavg = bg/bq; bavg4 = r4(bavg)
accts = [('ACCT-A',400),('ACCT-B',300),('ACCT-C',200)]
alloc = [(a, q, r2(q*bavg4)) for a,q in accts]
resid = bg - sum(x[2] for x in alloc)
# residual absorbed by the largest allocation (ACCT-A)
alloc_adj = [(alloc[0][0],alloc[0][1],alloc[0][2]+resid)] + alloc[1:]
out['ALLOC'] = dict(qty=bq, gross=str(bg), avg_exact=str(bavg), avg_4dp=str(bavg4),
    alloc=[(a,q,str(v)) for a,q,v in alloc], residual=str(resid), alloc_adjusted=[(a,q,str(v)) for a,q,v in alloc_adj])

# ---------- Wash sale (POS) ----------------------------------------------
ws_loss = D('100')*(D('31.50')-D('41.50'))
ws_new_basis = D('100')*D('33.00') + (-ws_loss)
out['WASH'] = dict(loss=str(ws_loss), new_basis=str(ws_new_basis), new_basis_ps=str(ws_new_basis/100))

# ---------- Corporate actions (CPA) ----------------------------------------
div = r2(D(1250)*D('0.24'))
backup = r2(div*D('0.24')); nra = r2(div*D('0.30'))
split_q = D(333)*D(3)/D(2); whole = int(split_q); frac = split_q - whole
cil = r2(frac*D('28.12'))
basis333 = D('9990.00'); new_ps = basis333/split_q
cil_basis = r2(new_ps*frac); cil_gain = cil - cil_basis
# GT-001 holding split 3:2
gt_split = D(1250)*3/2; gt_ps = r4(basis/gt_split)
# merger: 1 target -> 0.45 acq shares + 12.00 cash; holder 1,000 target, acq px 60.00
mq = 1000; ms = D(mq)*D('0.45'); mcash = D(mq)*D('12.00')
# election proration: cash pool 40% of consideration; elections cash 70% of shares -> prorate
cash_elect_shares = D('7000000'); total_shares = D('10000000'); cash_per = D('39.00')  # all-cash value
cash_pool_shares = total_shares*D('0.40')
pr = cash_pool_shares/cash_elect_shares
holder_cash_shares = r4(D(1000)*pr)
out['CPA'] = dict(cash_div=str(div), backup_wh=str(backup), nra_wh=str(nra), split_new=str(split_q),
    whole=whole, frac=str(frac), cil=str(cil), split_new_ps_basis=str(r6(new_ps)), cil_basis=str(cil_basis),
    cil_gain=str(cil_gain), gt_split_qty=str(gt_split), gt_split_ps=str(gt_ps), merger_shares=str(ms),
    merger_cash=str(mcash), proration=str(r6(pr)), holder_cash_shares=str(holder_cash_shares),
    holder_stock_shares=str(D(1000)-holder_cash_shares),
    elect_cash_amt=str(r2(holder_cash_shares*D('39.00'))),
    elect_new_shares=str(r4((D(1000)-holder_cash_shares)*D('0.65'))),
    elect_cil=str(r2(((D(1000)-holder_cash_shares)*D('0.65') - int((D(1000)-holder_cash_shares)*D('0.65')))*D('60.00'))))

# ---------- Advisory fee (FEE) ---------------------------------------------
def tiered_fee(aum):
    tiers=[(D('500000'),D('0.0100')),(D('500000'),D('0.0080')),(None,D('0.0060'))]
    rem,f=aum,D(0)
    for s,r in tiers:
        a = rem if s is None else min(rem,s); f+=a*r; rem-=a
        if rem<=0: break
    return f
aum = D('1250000'); annual = tiered_fee(aum)
q2 = r2(annual*D(91)/D(365))   # Q2 2026 Apr1-Jun30 = 91 days
pror = r2(annual*D(52)/D(365))  # funded 2026-05-10 -> 52 days to Jun30
blended = (annual/aum*100)
# household breakpoint: two accounts 700k + 550k aggregated
hh_fee = tiered_fee(D('1250000')); a1 = r2(hh_fee*D('700000')/D('1250000')); a2 = hh_fee - a1
solo = tiered_fee(D('700000')) + tiered_fee(D('550000'))
# mid-quarter withdrawal 200k on 2026-05-15 (46 days remain) -> refund
wd_refund = r2((tiered_fee(D('1250000'))-tiered_fee(D('1050000')))*D(47)/D(365))
out['FEE'] = dict(annual=str(annual), q2_days=91, q2_fee=str(q2), prorated_52d=str(pror),
    blended_pct=str(r4(blended)), hh_fee=str(hh_fee), hh_alloc=[str(a1),str(a2)], solo_total=str(solo),
    saving=str(solo-hh_fee), wd_refund_47d=str(wd_refund))

# ---------- Sweep interest (CSH) -------------------------------------------
tiers = [(D('0'),D('0.0045')),(D('100000'),D('0.0150')),(D('500000'),D('0.0300'))]
def sweep_rate(bal):
    r = tiers[0][1]
    for th, rt in tiers:
        if bal >= th: r = rt
    return r
balances = [(D('60000.00'),16),(D('7156.28'),15)]   # March 2026: 1-16 then 17-31 (GT-001 settles 17th)
acc = sum(b*sweep_rate(b)*n/D(365) for b,n in balances)
out['SWEEP'] = dict(daily=[(str(b),n,str(sweep_rate(b))) for b,n in balances], march_interest=str(r2(acc)),
                    unrounded=str(r6(acc)))

# ---------- Reg T margin (RSK/CSH) ----------------------------------------
sh, bp = 2000, D('50.00'); mv = sh*bp; init = mv*D('0.50'); debit = mv-init
house = D('0.30'); call_px = debit/(sh*(1-house)); reg_call_px = debit/(sh*(1-D('0.25')))
px2 = D('34.00'); mv2 = sh*px2; eq2 = mv2-debit; req2 = mv2*house; call_amt = req2-eq2
# cash to restore = deficiency; or securities to sell = deficiency/house
sell_val = r2(call_amt/house)
out['MARGIN'] = dict(mv=str(mv), initial=str(init), debit=str(debit), house_call_px=str(r4(call_px)),
    finra_call_px=str(r4(reg_call_px)), px2=str(px2), equity2=str(eq2), req2=str(req2), call=str(call_amt),
    liquidate_value=str(sell_val))
# margin interest: debit 50,000 base rate 8.25% + 0.75% spread, 31 days act/360
mi = r2(debit*D('0.0900')*D(31)/D(360))
out['MARGIN']['interest_31d']=str(mi)

# ---------- VaR (RSK) --------------------------------------------------------
z = 2.326348; mvA, mvB = 600000.0, 400000.0; sA, sB, rho = 0.012, 0.020, 0.35
varA = z*sA*mvA; varB = z*sB*mvB
port = z*math.sqrt((sA*mvA)**2+(sB*mvB)**2+2*rho*sA*mvA*sB*mvB)
var10 = port*math.sqrt(10)
out['VAR'] = dict(varA=round(varA,2), varB=round(varB,2), undiversified=round(varA+varB,2),
                  portfolio=round(port,2), diversification=round(varA+varB-port,2), var10d=round(var10,2))

# ---------- Performance TWR / MWR (PRT) -------------------------------------
# month: BMV 1,000,000 ; day10 contribution 100,000 (start of day) MV before flow 1,012,000; EMV 1,125,300
bmv, mv_pre, flow, emv = 1000000.0, 1012000.0, 100000.0, 1125300.0
r1 = mv_pre/bmv - 1; r2_ = emv/(mv_pre+flow) - 1; twr = (1+r1)*(1+r2_)-1
# Modified Dietz: 30 day month, flow at day 9 end (weight 21/30)
w = 21/30; md = (emv-bmv-flow)/(bmv+w*flow)
# IRR (daily) solve: bmv*(1+r)^30 + flow*(1+r)^21 = emv
lo,hi=-0.01,0.01
for _ in range(200):
    m=(lo+hi)/2
    if bmv*(1+m)**30+flow*(1+m)**21 > emv: hi=m
    else: lo=m
irr_m = (1+m)**30-1
out['PERF'] = dict(r1=round(r1*100,4), r2=round(r2_*100,4), twr=round(twr*100,4),
                   modified_dietz=round(md*100,4), irr_month=round(irr_m*100,4))

# ---------- Rebalancing drift (PRT) -----------------------------------------
# model 60/35/5 equity/fixed/cash; actual MV 1,250,000: 812,500 / 381,250 / 56,250
act = {'EQ':D('812500'),'FI':D('381250'),'CA':D('56250')}; tgt={'EQ':D('0.60'),'FI':D('0.35'),'CA':D('0.05')}
tot = sum(act.values())
drift = {k: str(r4((act[k]/tot - tgt[k])*100)) for k in act}
trades = {k: str(r2(tgt[k]*tot-act[k])) for k in act}
out['REBAL'] = dict(total=str(tot), drift_pct=drift, trades=trades)

# ---------- Advisor payout grid / clawback / split (ADV) ---------------------
grid = [(D('0'),D('0.30')),(D('250000'),D('0.35')),(D('500000'),D('0.40')),(D('1000000'),D('0.45'))]
def grid_rate(t12):
    r=grid[0][1]
    for th,rt in grid:
        if t12>=th: r=rt
    return r
# monthly: advisor A March production 61,250.00 (incl GT001 credit) T12 720,000
mprodA = D('61250.00'); payA = r2(mprodA*grid_rate(D('720000')))
# tier crossing mid-month (non-retroactive incremental): T12 before 492,000, month 20,000 -> 8,000 at 35%, 12,000 at 40%
cross = r2(D('8000')*D('0.35')+D('12000')*D('0.40'))
# deferred comp: 10% of payout above 20,000 deferred
defer = r2(max(D(0), payA-D('20000'))*D('0.10'))
# fee-based payout: 2,589.04 advisory fee, platform charge 0.05% annual of AUM per quarter pro rata
plat = r2(aum*D('0.0005')*D(91)/D(365)); fee_net = q2 - plat; fee_pay = r2(fee_net*D('0.40'))
out['ADV'] = dict(payA=str(payA), cross=str(cross), deferred=str(defer), platform=str(plat),
                  fee_net=str(fee_net), fee_payout=str(fee_pay))

# ---------- Recon (REC) ------------------------------------------------------
out['REC'] = dict(cash_tol='0.01', price_tol_pct='0.50')

# ---------- CNS net (STL) ----------------------------------------------------
cns = [('BUY',1250),('BUY',300),('SELL',400),('SELL',800)]
net = sum(q if s=='BUY' else -q for s,q in cns)
out['CNS'] = dict(net_shares=net)

# ---------- CUSIP check digit ------------------------------------------------
def cusip_cd(b):
    s=0
    for i,ch in enumerate(b):
        v = int(ch) if ch.isdigit() else ord(ch)-55
        if i%2==1: v*=2
        s += v//10 + v%10
    return (10 - s%10)%10
ids = {'TFAC':'99Z1TF10','BLPK':'99Z2BL10','NWND31':'99Z3NWAA','QRVX':'99Z4QR10'}
out['CUSIP'] = {k: v+str(cusip_cd(v)) for k,v in ids.items()}

out['DATES'] = {d: date.fromisoformat(d).strftime('%A') for d in ['2026-03-16','2026-03-17','2026-03-18','2026-03-19','2026-03-20','2026-03-31','2026-04-02','2026-04-03']}
print(json.dumps(out, indent=1, default=str))
