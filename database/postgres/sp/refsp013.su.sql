-- wcl_ref.refsp013: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL REFSP013
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql REFSP013)
CREATE OR REPLACE PROCEDURE wcl_ref.refsp013(
    IN p_request_id char(36),
    IN p_security_id char(12),
    IN p_settle_date char(8),
    IN p_face numeric(13,2),
    INOUT p_accrued numeric(13,2) DEFAULT NULL,
    INOUT p_days numeric(5,0) DEFAULT NULL,
    INOUT p_period_days numeric(5,0) DEFAULT NULL,
    INOUT p_accrual_start char(8) DEFAULT NULL,
    INOUT p_next_coupon char(8) DEFAULT NULL,
    INOUT p_convention char(4) DEFAULT NULL,
    INOUT p_odd_period char(5) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_security_id': p_security_id, 'p_settle_date': p_settle_date, 'p_face': p_face}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'REFSP013'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE REFSP013: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_accrued'], r['p_days'], r['p_period_days'], r['p_accrual_start'], r['p_next_coupon'], r['p_convention'], r['p_odd_period'], r['p_result_code'], r['p_result_msg'])
$$;

