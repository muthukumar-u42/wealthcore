-- wcl_ref.refsp010: DB2-compatible wrapper -> wc-spbridge -> GnuCOBOL REFSP010
-- SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0 (generated: spbridge.py --sql REFSP010)
CREATE OR REPLACE PROCEDURE wcl_ref.refsp010(
    IN p_request_id char(36),
    IN p_function char(4),
    IN p_calendar char(5),
    IN p_date_in char(8),
    IN p_date_in2 char(8),
    IN p_days numeric(5,0),
    INOUT p_date_out char(8) DEFAULT NULL,
    INOUT p_count numeric(7,0) DEFAULT NULL,
    INOUT p_is_bus_day char(1) DEFAULT NULL,
    INOUT p_month_end char(1) DEFAULT NULL,
    INOUT p_early_close char(1) DEFAULT NULL,
    INOUT p_holiday char(30) DEFAULT NULL,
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
args = {'p_request_id': p_request_id, 'p_function': p_function, 'p_calendar': p_calendar, 'p_date_in': p_date_in, 'p_date_in2': p_date_in2, 'p_days': p_days}
args = {k: (str(v) if v is not None else None) for k, v in args.items()}
p = subprocess.run(['python3', root + '/runtime/spbridge/spbridge.py', 'REFSP010'], input=json.dumps(args),
                   capture_output=True, text=True, env=env, timeout=60)
if p.returncode != 0:
    plpy.error('WC-SP-002 BRIDGE FAILURE REFSP010: ' + (p.stderr or p.stdout)[-400:], sqlstate='38W01')
r = json.loads(p.stdout.strip().splitlines()[-1])
return (r['p_date_out'], r['p_count'], r['p_is_bus_day'], r['p_month_end'], r['p_early_close'], r['p_holiday'], r['p_result_code'], r['p_result_msg'])
$$;

