-- wcl_csh.cshsp001: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL CSHSP001
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql CSHSP001)
CREATE OR REPLACE PROCEDURE wcl_csh.cshsp001(
    IN p_request_id char(36),
    IN p_account_no char(10),
    IN p_as_of char(8),
    INOUT p_bus_date char(10) DEFAULT NULL,
    INOUT p_cash_bal numeric(15,2) DEFAULT NULL,
    INOUT p_sweep_bal numeric(15,2) DEFAULT NULL,
    INOUT p_margin_bal numeric(15,2) DEFAULT NULL,
    INOUT p_short_bal numeric(15,2) DEFAULT NULL,
    INOUT p_pending_cr numeric(15,2) DEFAULT NULL,
    INOUT p_pending_dr numeric(15,2) DEFAULT NULL,
    INOUT p_available numeric(15,2) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_account_no': p_account_no, 'p_as_of': p_as_of}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'CSHSP001'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE CSHSP001: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_bus_date'], r['p_cash_bal'], r['p_sweep_bal'], r['p_margin_bal'], r['p_short_bal'], r['p_pending_cr'], r['p_pending_dr'], r['p_available'], r['p_result_code'], r['p_result_msg'])
$$;

