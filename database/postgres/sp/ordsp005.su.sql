-- wcl_ord.ordsp005: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL ORDSP005
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql ORDSP005)
CREATE OR REPLACE PROCEDURE wcl_ord.ordsp005(
    IN p_request_id char(36),
    IN p_order_id char(16),
    INOUT p_status char(2) DEFAULT NULL,
    INOUT p_account_no char(10) DEFAULT NULL,
    INOUT p_side char(2) DEFAULT NULL,
    INOUT p_security_id char(12) DEFAULT NULL,
    INOUT p_qty numeric(17,4) DEFAULT NULL,
    INOUT p_order_type char(2) DEFAULT NULL,
    INOUT p_limit_px numeric(15,6) DEFAULT NULL,
    INOUT p_tif char(3) DEFAULT NULL,
    INOUT p_created_ts char(26) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_order_id': p_order_id}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'ORDSP005'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE ORDSP005: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_status'], r['p_account_no'], r['p_side'], r['p_security_id'], r['p_qty'], r['p_order_type'], r['p_limit_px'], r['p_tif'], r['p_created_ts'], r['p_result_code'], r['p_result_msg'])
$$;

