-- wcl_adv.advsp001: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL ADVSP001
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql ADVSP001)
CREATE OR REPLACE PROCEDURE wcl_adv.advsp001(
    IN p_request_id char(36),
    IN p_advisor_id char(8),
    IN p_name char(40),
    IN p_crd_no char(20),
    IN p_hire_date char(8),
    IN p_branch char(6),
    IN p_registrations char(40),
    IN p_states char(40),
    IN p_user char(8),
    INOUT p_advisor_id_out char(8) DEFAULT NULL,
    INOUT p_status char(10) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_advisor_id': p_advisor_id, 'p_name': p_name, 'p_crd_no': p_crd_no, 'p_hire_date': p_hire_date, 'p_branch': p_branch, 'p_registrations': p_registrations, 'p_states': p_states, 'p_user': p_user}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'ADVSP001'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE ADVSP001: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_advisor_id_out'], r['p_status'], r['p_result_code'], r['p_result_msg'])
$$;

