-- wcl_cli.clisp006: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL CLISP006
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql CLISP006)
CREATE OR REPLACE PROCEDURE wcl_cli.clisp006(
    IN p_request_id char(36),
    IN p_account_no char(10),
    IN p_check_in char(1),
    INOUT p_client_id char(10) DEFAULT NULL,
    INOUT p_acct_type char(2) DEFAULT NULL,
    INOUT p_status char(8) DEFAULT NULL,
    INOUT p_check_digit char(1) DEFAULT NULL,
    INOUT p_aml_rating char(4) DEFAULT NULL,
    INOUT p_cip_status char(4) DEFAULT NULL,
    INOUT p_restrictions char(45) DEFAULT NULL,
    INOUT p_buy_blocked char(1) DEFAULT NULL,
    INOUT p_sell_blocked char(1) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_account_no': p_account_no, 'p_check_in': p_check_in}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'CLISP006'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE CLISP006: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_client_id'], r['p_acct_type'], r['p_status'], r['p_check_digit'], r['p_aml_rating'], r['p_cip_status'], r['p_restrictions'], r['p_buy_blocked'], r['p_sell_blocked'], r['p_result_code'], r['p_result_msg'])
$$;

