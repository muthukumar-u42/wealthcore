-- wcl_trd.trdsp006: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL TRDSP006
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql TRDSP006)
CREATE OR REPLACE PROCEDURE wcl_trd.trdsp006(
    IN p_request_id char(36),
    IN p_account_no char(10),
    IN p_security_id char(12),
    IN p_side char(2),
    IN p_quantity numeric(17,4),
    IN p_price numeric(15,6),
    IN p_accrued numeric(13,2),
    IN p_trade_date char(8),
    IN p_sched_id char(8),
    IN p_edelivery char(1),
    IN p_hh_aum numeric(15,2),
    INOUT p_principal numeric(15,2) DEFAULT NULL,
    INOUT p_commission numeric(11,2) DEFAULT NULL,
    INOUT p_sec_fee numeric(9,2) DEFAULT NULL,
    INOUT p_taf_fee numeric(9,2) DEFAULT NULL,
    INOUT p_handling numeric(9,2) DEFAULT NULL,
    INOUT p_net_amount numeric(15,2) DEFAULT NULL,
    INOUT p_waiver_cd char(2) DEFAULT NULL,
    INOUT p_sched_used char(8) DEFAULT NULL,
    INOUT p_asset_class char(2) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_account_no': p_account_no, 'p_security_id': p_security_id, 'p_side': p_side, 'p_quantity': p_quantity, 'p_price': p_price, 'p_accrued': p_accrued, 'p_trade_date': p_trade_date, 'p_sched_id': p_sched_id, 'p_edelivery': p_edelivery, 'p_hh_aum': p_hh_aum}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'TRDSP006'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE TRDSP006: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_principal'], r['p_commission'], r['p_sec_fee'], r['p_taf_fee'], r['p_handling'], r['p_net_amount'], r['p_waiver_cd'], r['p_sched_used'], r['p_asset_class'], r['p_result_code'], r['p_result_msg'])
$$;

