#!/bin/sh
# Run as the PostgreSQL maintenance account without a tty. Existing roles and
# their passwords are never overwritten. Supply secrets on the DB host only.
set -eu
psql_admin() {
  psql -X -v ON_ERROR_STOP=1 -U "${PGUSER:-postgres}" -d postgres "$@"
}
create_login() {
  role=$1
  secret=$2
  if [ "$(psql_admin -Atc "SELECT 1 FROM pg_roles WHERE rolname='$role'")" = 1 ]; then
    return
  fi
  [ -s "$secret" ] || { echo "Missing $secret" >&2; exit 1; }
  psql_admin -c "CREATE ROLE $role LOGIN"
  # psql sends a SCRAM verifier instead of putting plaintext in SQL or argv.
  { cat "$secret"; printf '\n'; cat "$secret"; printf '\n'; } |
    sed '/^$/d' | PGOPTIONS='-c password_encryption=scram-sha-256' psql_admin -c "\\password $role"
}
create_login grafana "${GRAFANA_PASSWORD_FILE:-/run/secrets/grafana_pg}"
create_login airim_exporter "${EXPORTER_PASSWORD_FILE:-/run/secrets/exporter_pg}"
psql_admin <<'SQL'
SELECT 'CREATE DATABASE grafana OWNER grafana'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'grafana') \gexec
GRANT pg_monitor TO airim_exporter;
REVOKE ALL ON DATABASE grafana FROM PUBLIC;
SQL
