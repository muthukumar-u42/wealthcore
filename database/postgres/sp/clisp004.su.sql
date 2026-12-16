-- wcl_cli.clisp004: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL CLISP004
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql CLISP004)
CREATE OR REPLACE PROCEDURE wcl_cli.clisp004(
    IN p_request_id char(36),
    IN p_scope char(1),
    IN p_account_no char(10),
    IN p_client_id char(10),
    IN p_asset_class char(4),
    IN p_method char(4),
    IN p_dtc_part char(4),
    IN p_agent_id char(11),
    IN p_agent_account char(20),
    IN p_beneficiary char(40),
    IN p_maker char(8),
    IN p_checker char(8),
    IN p_callback char(1),
    INOUT p_ssi_id char(12) DEFAULT NULL,
    INOUT p_replaced_ssi_id char(12) DEFAULT NULL,
    INOUT p_out_account char(10) DEFAULT NULL,
    INOUT p_out_client char(10) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_scope': p_scope, 'p_account_no': p_account_no, 'p_client_id': p_client_id, 'p_asset_class': p_asset_class, 'p_method': p_method, 'p_dtc_part': p_dtc_part, 'p_agent_id': p_agent_id, 'p_agent_account': p_agent_account, 'p_beneficiary': p_beneficiary, 'p_maker': p_maker, 'p_checker': p_checker, 'p_callback': p_callback}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'CLISP004'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE CLISP004: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_ssi_id'], r['p_replaced_ssi_id'], r['p_out_account'], r['p_out_client'], r['p_result_code'], r['p_result_msg'])
$$;

