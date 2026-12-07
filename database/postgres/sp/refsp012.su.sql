-- wcl_ref.refsp012: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL REFSP012
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql REFSP012)
CREATE OR REPLACE PROCEDURE wcl_ref.refsp012(
    IN p_request_id char(36),
    IN p_security_id char(12),
    IN p_as_of char(8),
    INOUT p_price numeric(15,6) DEFAULT NULL,
    INOUT p_price_date char(8) DEFAULT NULL,
    INOUT p_source char(4) DEFAULT NULL,
    INOUT p_source_rank numeric(1,0) DEFAULT NULL,
    INOUT p_status char(16) DEFAULT NULL,
    INOUT p_basis char(12) DEFAULT NULL,
    INOUT p_stale_flag char(2) DEFAULT NULL,
    INOUT p_days_old numeric(5,0) DEFAULT NULL,
    INOUT p_pending char(1) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_security_id': p_security_id, 'p_as_of': p_as_of}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'REFSP012'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE REFSP012: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_price'], r['p_price_date'], r['p_source'], r['p_source_rank'], r['p_status'], r['p_basis'], r['p_stale_flag'], r['p_days_old'], r['p_pending'], r['p_result_code'], r['p_result_msg'])
$$;

