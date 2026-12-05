-- wcl_ref.refsp011: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL REFSP011
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql REFSP011)
CREATE OR REPLACE PROCEDURE wcl_ref.refsp011(
    IN p_request_id char(36),
    IN p_key_type char(1),
    IN p_key_value char(12),
    INOUT p_security_id char(12) DEFAULT NULL,
    INOUT p_cusip char(9) DEFAULT NULL,
    INOUT p_isin char(12) DEFAULT NULL,
    INOUT p_symbol char(10) DEFAULT NULL,
    INOUT p_description char(60) DEFAULT NULL,
    INOUT p_asset_class char(2) DEFAULT NULL,
    INOUT p_status char(8) DEFAULT NULL,
    INOUT p_risk_class numeric(1,0) DEFAULT NULL,
    INOUT p_marginable char(1) DEFAULT NULL,
    INOUT p_tradable char(1) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_key_type': p_key_type, 'p_key_value': p_key_value}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'REFSP011'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE REFSP011: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_security_id'], r['p_cusip'], r['p_isin'], r['p_symbol'], r['p_description'], r['p_asset_class'], r['p_status'], r['p_risk_class'], r['p_marginable'], r['p_tradable'], r['p_result_code'], r['p_result_msg'])
$$;

