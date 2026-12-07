-- wcl_trd.trdsp001: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL TRDSP001
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql TRDSP001)
CREATE OR REPLACE PROCEDURE wcl_trd.trdsp001(
    IN p_request_id char(36),
    IN p_trade_id char(20),
    INOUT p_order_id char(16) DEFAULT NULL,
    INOUT p_account_no char(10) DEFAULT NULL,
    INOUT p_side char(2) DEFAULT NULL,
    INOUT p_security_id char(12) DEFAULT NULL,
    INOUT p_symbol char(10) DEFAULT NULL,
    INOUT p_trade_date char(8) DEFAULT NULL,
    INOUT p_settle_date char(8) DEFAULT NULL,
    INOUT p_filled_qty numeric(17,4) DEFAULT NULL,
    INOUT p_avg_price numeric(15,6) DEFAULT NULL,
    INOUT p_principal numeric(15,2) DEFAULT NULL,
    INOUT p_accrued_int numeric(13,2) DEFAULT NULL,
    INOUT p_commission numeric(11,2) DEFAULT NULL,
    INOUT p_sec_fee numeric(9,2) DEFAULT NULL,
    INOUT p_taf_fee numeric(9,2) DEFAULT NULL,
    INOUT p_other_fee numeric(9,2) DEFAULT NULL,
    INOUT p_net_amount numeric(15,2) DEFAULT NULL,
    INOUT p_status char(2) DEFAULT NULL,
    INOUT p_stage char(3) DEFAULT NULL,
    INOUT p_confirm_no char(12) DEFAULT NULL,
    INOUT p_reversal_ind char(1) DEFAULT NULL,
    INOUT p_orig_trade_id char(20) DEFAULT NULL,
    INOUT p_advisor_id char(8) DEFAULT NULL,
    INOUT p_result_code char(4) DEFAULT NULL,
    INOUT p_result_msg char(200) DEFAULT NULL)
LANGUAGE plpython3u AS $$
import json, os, subprocess
env = dict(os.environ)
cfg = plpy.execute("SELECT current_setting('wc.root', true) AS root, current_setting('wc.datasrc', true) AS ds, "
                   "current_setting('wc.datasrc_usr', true) AS u, current_setting('wc.datasrc_pwd', true) AS p")[0]
root = cfg['root'] or '/workspace/wealthcore'
env.update(WC_ROOT=root, DATASRC=cfg['ds'] or 'pgsql://localhost:5433/wealthcore',
           DATASRC_USR=cfg['u'] or 'wcl', DATASRC_PWD=cfg['p'] or 'wcl',
           GIXSQL_AUTOCOMMIT='OFF', LD_LIBRARY_PATH='/usr/local/lib:' + env.get('LD_LIBRARY_PATH', ''))
args = {'p_request_id': p_request_id, 'p_trade_id': p_trade_id}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'TRDSP001'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE TRDSP001: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_order_id'], r['p_account_no'], r['p_side'], r['p_security_id'], r['p_symbol'], r['p_trade_date'], r['p_settle_date'], r['p_filled_qty'], r['p_avg_price'], r['p_principal'], r['p_accrued_int'], r['p_commission'], r['p_sec_fee'], r['p_taf_fee'], r['p_other_fee'], r['p_net_amount'], r['p_status'], r['p_stage'], r['p_confirm_no'], r['p_reversal_ind'], r['p_orig_trade_id'], r['p_advisor_id'], r['p_result_code'], r['p_result_msg'])
$$;

