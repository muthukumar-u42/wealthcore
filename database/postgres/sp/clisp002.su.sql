-- wcl_cli.clisp002: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL CLISP002
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql CLISP002)
CREATE OR REPLACE PROCEDURE wcl_cli.clisp002(
    IN p_request_id char(36),
    IN p_client_id char(10),
    IN p_acct_type char(2),
    IN p_advisor_id char(8),
    IN p_fee_schedule_id char(8),
    IN p_lot_method char(4),
    IN p_margin_agreement char(8),
    IN p_request_json char(500),
    INOUT p_account_no char(10) DEFAULT NULL,
    INOUT p_acct_check char(1) DEFAULT NULL,
    INOUT p_status char(8) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_client_id': p_client_id, 'p_acct_type': p_acct_type, 'p_advisor_id': p_advisor_id, 'p_fee_schedule_id': p_fee_schedule_id, 'p_lot_method': p_lot_method, 'p_margin_agreement': p_margin_agreement, 'p_request_json': p_request_json}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'CLISP002'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE CLISP002: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_account_no'], r['p_acct_check'], r['p_status'], r['p_result_code'], r['p_result_msg'])
$$;

