#!/usr/bin/env bash
# Create the local WealthCore PostgreSQL 16 database (DB2 substitute) and apply DDL.
# SAMPLE INVENTORY - TERRAFORTUNA TECHNOLOGIES PVT. LTD. - APACHE-2.0
# Local dev only: role wcl / password wcl (synthetic data, loopback only). Override with WC_PG_*.
set -euo pipefail
cd "$(dirname "$0")/../.."
PORT=${WC_PG_PORT:-5433}; DB=${WC_PG_DB:-wealthcore}; USER_=${WC_PG_USER:-wcl}; PASS=${WC_PG_PASSWORD:-wcl}
PSQL_SU="sudo -n -u postgres psql -p $PORT -v ON_ERROR_STOP=1 -q"
python3 database/tools/gen_ddl.py
python3 database/tools/gen_pg_seed.py
for sp in $(python3 -c "import yaml;print(' '.join(yaml.safe_load(open('runtime/spbridge/procs.yaml'))))"); do
  lc=$(echo "$sp" | tr 'A-Z' 'a-z')
  python3 runtime/spbridge/spbridge.py --sql "$sp" > "database/postgres/sp/$lc.su.sql"
done
$PSQL_SU -d postgres -tc "SELECT 1 FROM pg_roles WHERE rolname='$USER_'" | grep -q 1 || \
  $PSQL_SU -d postgres -c "CREATE ROLE $USER_ LOGIN PASSWORD '$PASS'"
$PSQL_SU -d postgres -c "ALTER ROLE $USER_ LOGIN PASSWORD '$PASS'"
$PSQL_SU -d postgres -tc "SELECT 1 FROM pg_database WHERE datname='$DB'" | grep -q 1 || \
  $PSQL_SU -d postgres -c "CREATE DATABASE $DB OWNER $USER_"
$PSQL_SU -d postgres -c "ALTER DATABASE $DB OWNER TO $USER_"
$PSQL_SU -d "$DB" -c "CREATE EXTENSION IF NOT EXISTS plpython3u"
for f in database/postgres/ddl/*.sql database/postgres/sp/*.sql database/postgres/seed/*.sql; do
  [ -f "$f" ] || continue
  case "$f" in *.su.sql) continue;; esac
  echo "apply $f"
  PGOPTIONS="-c client_min_messages=warning" PGPASSWORD=$PASS psql -h localhost -p "$PORT" -U "$USER_" -d "$DB" -v ON_ERROR_STOP=1 -q -f "$f"
done
# the plpython bridge runs as the session user; plpython3u is untrusted, so the
# bridge functions are created by the superuser (database/postgres/sp/*.su.sql)
for f in database/postgres/sp/*.su.sql; do
  [ -f "$f" ] || continue
  echo "apply (superuser) $f"; $PSQL_SU -d "$DB" -f "$f"
done
for sch in $(python3 -c "import yaml;print(' '.join(sorted({v['schema'] for v in yaml.safe_load(open('runtime/spbridge/procs.yaml')).values()})))"); do
  $PSQL_SU -d "$DB" -c "GRANT EXECUTE ON ALL PROCEDURES IN SCHEMA $sch TO $USER_"
done
echo "PG READY: postgresql://$USER_@localhost:$PORT/$DB"
