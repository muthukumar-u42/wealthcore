-- wcl_csh.cshsp006: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL CSHSP006
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql CSHSP006)
CREATE OR REPLACE PROCEDURE wcl_csh.cshsp006(
    IN p_request_id char(36),
    IN p_account_no char(10),
    IN p_type_filter char(8),
    IN p_from_date char(8),
    IN p_to_date char(8),
    IN p_after_key char(28),
    IN p_page_size numeric(3,0),
    INOUT p_total numeric(9,0) DEFAULT NULL,
    INOUT p_credits numeric(15,2) DEFAULT NULL,
    INOUT p_debits numeric(15,2) DEFAULT NULL,
    INOUT p_net numeric(15,2) DEFAULT NULL,
    INOUT p_count numeric(3,0) DEFAULT NULL,
    INOUT p_more char(1) DEFAULT NULL,
    INOUT p_next_key char(28) DEFAULT NULL,
    INOUT p_rows char(2000) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_account_no': p_account_no, 'p_type_filter': p_type_filter, 'p_from_date': p_from_date, 'p_to_date': p_to_date, 'p_after_key': p_after_key, 'p_page_size': p_page_size}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'CSHSP006'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE CSHSP006: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_total'], r['p_credits'], r['p_debits'], r['p_net'], r['p_count'], r['p_more'], r['p_next_key'], r['p_rows'], r['p_result_code'], r['p_result_msg'])
$$;

