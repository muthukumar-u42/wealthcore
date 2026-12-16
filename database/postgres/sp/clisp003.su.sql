-- wcl_cli.clisp003: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL CLISP003
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql CLISP003)
CREATE OR REPLACE PROCEDURE wcl_cli.clisp003(
    IN p_request_id char(36),
    IN p_client_id char(10),
    IN p_objective char(12),
    IN p_risk_tolerance char(1),
    IN p_time_horizon char(2),
    IN p_liquidity_need char(4),
    IN p_liquid_net_worth char(15),
    IN p_risk_rating char(4),
    IN p_pep_flag char(1),
    IN p_w9_status char(4),
    IN p_user char(8),
    INOUT p_out_objective char(12) DEFAULT NULL,
    INOUT p_out_risk_tolerance char(1) DEFAULT NULL,
    INOUT p_out_time_horizon char(2) DEFAULT NULL,
    INOUT p_out_liquidity_need char(4) DEFAULT NULL,
    INOUT p_out_liquid_net_worth char(17) DEFAULT NULL,
    INOUT p_profile_date char(10) DEFAULT NULL,
    INOUT p_accounts char(4) DEFAULT NULL,
    INOUT p_changes char(1) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_client_id': p_client_id, 'p_objective': p_objective, 'p_risk_tolerance': p_risk_tolerance, 'p_time_horizon': p_time_horizon, 'p_liquidity_need': p_liquidity_need, 'p_liquid_net_worth': p_liquid_net_worth, 'p_risk_rating': p_risk_rating, 'p_pep_flag': p_pep_flag, 'p_w9_status': p_w9_status, 'p_user': p_user}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'CLISP003'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE CLISP003: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_out_objective'], r['p_out_risk_tolerance'], r['p_out_time_horizon'], r['p_out_liquidity_need'], r['p_out_liquid_net_worth'], r['p_profile_date'], r['p_accounts'], r['p_changes'], r['p_result_code'], r['p_result_msg'])
$$;

