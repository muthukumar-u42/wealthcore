-- wcl_adv.advsp006: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL ADVSP006
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql ADVSP006)
CREATE OR REPLACE PROCEDURE wcl_adv.advsp006(
    IN p_advisor_id char(8),
    IN p_period char(6),
    INOUT p_gross_prod char(20) DEFAULT NULL,
    INOUT p_adjusted_prod char(20) DEFAULT NULL,
    INOUT p_payout char(40) DEFAULT NULL,
    INOUT p_deferred char(40) DEFAULT NULL,
    INOUT p_clawbacks char(40) DEFAULT NULL,
    INOUT p_net char(20) DEFAULT NULL,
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
args = {'p_advisor_id': p_advisor_id, 'p_period': p_period}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'ADVSP006'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE ADVSP006: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_gross_prod'], r['p_adjusted_prod'], r['p_payout'], r['p_deferred'], r['p_clawbacks'], r['p_net'], r['p_result_code'], r['p_result_msg'])
$$;

