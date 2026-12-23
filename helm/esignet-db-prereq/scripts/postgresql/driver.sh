# shellcheck shell=bash
# PostgreSQL adapter for db-prereq.sh. Uses psql.
# Extra optional env: DB_SCHEMA (default esignet), DB_DEFAULT_DB (default postgres)

DB_SCHEMA="${DB_SCHEMA:-esignet}"
export DB_PASSWORD PGCONNECT_TIMEOUT=10

_psql() { # <user> <password> <database> [psql args...]
  local user=$1 password=$2 database=$3
  shift 3
  PGPASSWORD="$password" psql -X -q -v ON_ERROR_STOP=1 \
    -h "$DB_HOST" -p "$DB_PORT" -U "$user" -d "$database" "$@"
}

db_ping() {
  _psql "$DB_SU_USER" "$DB_SU_PASSWORD" "${DB_DEFAULT_DB:-postgres}" -c 'SELECT 1' >/dev/null
}

# Scripts can use the psql variables db_name, db_user, db_schema and db_password.
# The password is read from the environment so that it never shows in a process list.
db_run_script() {
  { printf '%s\n' "\\set db_password \`printf %s \"\$DB_PASSWORD\"\`"; cat "$1"; } |
    _psql "$DB_SU_USER" "$DB_SU_PASSWORD" "${DB_DEFAULT_DB:-postgres}" \
      -v db_name="$DB_NAME" -v db_user="$DB_USER" -v db_schema="$DB_SCHEMA"
}

db_verify() {
  _psql "$DB_USER" "$DB_PASSWORD" "$DB_NAME" -v db_schema="$DB_SCHEMA" <<'SQL'
BEGIN;
CREATE TABLE :"db_schema".db_prereq_check (id int);
ROLLBACK;
SQL
}
