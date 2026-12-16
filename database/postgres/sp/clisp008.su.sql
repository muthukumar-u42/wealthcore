-- wcl_cli.clisp008: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL CLISP008
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql CLISP008)
CREATE OR REPLACE PROCEDURE wcl_cli.clisp008(
    IN p_request_id char(36),
    IN p_account_no char(10),
    IN p_action char(1),
    IN p_beneficiary_id char(20),
    IN p_tier char(1),
    IN p_name char(40),
    IN p_relation char(8),
    IN p_dob char(8),
    IN p_share char(6),
    IN p_user char(8),
    INOUT p_out_beneficiary_id char(20) DEFAULT NULL,
    INOUT p_active_count char(4) DEFAULT NULL,
    INOUT p_primary_total char(6) DEFAULT NULL,
    INOUT p_contingent_total char(6) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_account_no': p_account_no, 'p_action': p_action, 'p_beneficiary_id': p_beneficiary_id, 'p_tier': p_tier, 'p_name': p_name, 'p_relation': p_relation, 'p_dob': p_dob, 'p_share': p_share, 'p_user': p_user}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'CLISP008'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE CLISP008: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_out_beneficiary_id'], r['p_active_count'], r['p_primary_total'], r['p_contingent_total'], r['p_result_code'], r['p_result_msg'])
$$;

