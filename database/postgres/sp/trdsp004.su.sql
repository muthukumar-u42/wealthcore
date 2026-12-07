-- wcl_trd.trdsp004: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL TRDSP004
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql TRDSP004)
CREATE OR REPLACE PROCEDURE wcl_trd.trdsp004(
    IN p_request_id char(36),
    IN p_cancel_req_id char(16),
    IN p_decision char(1),
    IN p_checker char(8),
    IN p_checker_role char(8),
    IN p_decision_text char(60),
    INOUT p_status char(2) DEFAULT NULL,
    INOUT p_trade_id char(20) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_cancel_req_id': p_cancel_req_id, 'p_decision': p_decision, 'p_checker': p_checker, 'p_checker_role': p_checker_role, 'p_decision_text': p_decision_text}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'TRDSP004'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE TRDSP004: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_status'], r['p_trade_id'], r['p_result_code'], r['p_result_msg'])
$$;

