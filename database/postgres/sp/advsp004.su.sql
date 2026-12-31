-- wcl_adv.advsp004: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL ADVSP004
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql ADVSP004)
CREATE OR REPLACE PROCEDURE wcl_adv.advsp004(
    IN p_request_id char(36),
    IN p_agreement_id char(12),
    IN p_rep_code char(8),
    IN p_eff_from char(8),
    IN p_eff_to char(8),
    IN p_bus_date char(8),
    IN p_legs char(120),
    IN p_approved char(80),
    IN p_branch_mgr char(1),
    IN p_compliance char(1),
    IN p_finance char(1),
    IN p_user char(8),
    INOUT p_agreement_out char(12) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_agreement_id': p_agreement_id, 'p_rep_code': p_rep_code, 'p_eff_from': p_eff_from, 'p_eff_to': p_eff_to, 'p_bus_date': p_bus_date, 'p_legs': p_legs, 'p_approved': p_approved, 'p_branch_mgr': p_branch_mgr, 'p_compliance': p_compliance, 'p_finance': p_finance, 'p_user': p_user}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'ADVSP004'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE ADVSP004: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_agreement_out'], r['p_status'], r['p_result_code'], r['p_result_msg'])
$$;

