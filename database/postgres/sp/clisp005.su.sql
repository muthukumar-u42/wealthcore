-- wcl_cli.clisp005: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL CLISP005
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql CLISP005)
CREATE OR REPLACE PROCEDURE wcl_cli.clisp005(
    IN p_request_id char(36),
    IN p_client_id char(10),
    IN p_result_type char(2),
    IN p_decision char(1),
    IN p_approver char(8),
    IN p_note char(120),
    INOUT p_cip_status char(4) DEFAULT NULL,
    INOUT p_next_review char(10) DEFAULT NULL,
    INOUT p_event_id char(20) DEFAULT NULL,
    INOUT p_lifted char(4) DEFAULT NULL,
    INOUT p_accounts_changed char(4) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_client_id': p_client_id, 'p_result_type': p_result_type, 'p_decision': p_decision, 'p_approver': p_approver, 'p_note': p_note}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'CLISP005'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE CLISP005: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_cip_status'], r['p_next_review'], r['p_event_id'], r['p_lifted'], r['p_accounts_changed'], r['p_result_code'], r['p_result_msg'])
$$;

