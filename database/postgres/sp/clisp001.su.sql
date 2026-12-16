-- wcl_cli.clisp001: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL CLISP001
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql CLISP001)
CREATE OR REPLACE PROCEDURE wcl_cli.clisp001(
    IN p_request_id char(36),
    IN p_client_type char(4),
    IN p_last_name char(30),
    IN p_first_name char(30),
    IN p_dob char(8),
    IN p_tax_id_hash char(16),
    IN p_tin_type char(4),
    IN p_citizenship char(2),
    IN p_residence char(2),
    IN p_addr_line1 char(40),
    IN p_employment char(4),
    IN p_trusted_contact char(1),
    IN p_pep_flag char(1),
    IN p_risk_tolerance char(1),
    IN p_objective char(12),
    IN p_liquid_net_worth char(16),
    IN p_w9_status char(4),
    IN p_w8_sign_date char(8),
    IN p_force_new char(1),
    IN p_approved_by char(8),
    IN p_user char(8),
    INOUT p_client_id char(10) DEFAULT NULL,
    INOUT p_status char(10) DEFAULT NULL,
    INOUT p_cip_status char(4) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_client_type': p_client_type, 'p_last_name': p_last_name, 'p_first_name': p_first_name, 'p_dob': p_dob, 'p_tax_id_hash': p_tax_id_hash, 'p_tin_type': p_tin_type, 'p_citizenship': p_citizenship, 'p_residence': p_residence, 'p_addr_line1': p_addr_line1, 'p_employment': p_employment, 'p_trusted_contact': p_trusted_contact, 'p_pep_flag': p_pep_flag, 'p_risk_tolerance': p_risk_tolerance, 'p_objective': p_objective, 'p_liquid_net_worth': p_liquid_net_worth, 'p_w9_status': p_w9_status, 'p_w8_sign_date': p_w8_sign_date, 'p_force_new': p_force_new, 'p_approved_by': p_approved_by, 'p_user': p_user}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'CLISP001'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE CLISP001: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_client_id'], r['p_status'], r['p_cip_status'], r['p_result_code'], r['p_result_msg'])
$$;

