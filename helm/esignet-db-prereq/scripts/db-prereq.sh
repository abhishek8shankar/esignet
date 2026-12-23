#!/bin/bash
# DB-agnostic engine for the superuser steps eSignet cannot do itself: creating the
# database, the application user and its permissions. It knows nothing about any
# particular DB system; everything specific lives in <scripts dir>/<DB_TYPE>/:
#   driver.sh     defines db_ping, db_run_script <file> and db_verify
#   NN_name.sql   scripts, run as the superuser in file name order
# Every script must be safe to run again on an existing database.
#
# Required env: DB_TYPE DB_HOST DB_PORT DB_NAME DB_USER DB_PASSWORD DB_SU_USER DB_SU_PASSWORD
# Optional env: DB_WAIT_SECONDS (default 120), DB_PREREQ_SCRIPTS_DIR (default: this directory)

set -euo pipefail

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') db-prereq: $*"; }
die() { log "ERROR: $*" >&2; exit 1; }

for var in DB_TYPE DB_HOST DB_PORT DB_NAME DB_USER DB_PASSWORD DB_SU_USER DB_SU_PASSWORD; do
  [[ -n "${!var:-}" ]] || die "$var is not set"
done

[[ "$DB_TYPE" =~ ^[a-z0-9]+$ ]] || die "invalid DB_TYPE '$DB_TYPE'"
for var in DB_NAME DB_USER; do
  [[ "${!var}" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || die "$var may contain only letters, digits and underscores"
done
[[ "$DB_USER" != "$DB_SU_USER" ]] || die "DB_USER must not be the superuser"

SCRIPTS_DIR="${DB_PREREQ_SCRIPTS_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
TYPE_DIR="$SCRIPTS_DIR/$DB_TYPE"
[[ -f "$TYPE_DIR/driver.sh" ]] || die "unsupported DB_TYPE '$DB_TYPE': $TYPE_DIR/driver.sh not found"

# shellcheck source=/dev/null
source "$TYPE_DIR/driver.sh"
for fn in db_ping db_run_script db_verify; do
  declare -F "$fn" >/dev/null || die "$TYPE_DIR/driver.sh does not define $fn"
done

shopt -s nullglob
scripts=("$TYPE_DIR"/[0-9][0-9]_*.sql)
[[ ${#scripts[@]} -gt 0 ]] || die "no NN_*.sql scripts in $TYPE_DIR"

log "connecting to $DB_TYPE at $DB_HOST:$DB_PORT as $DB_SU_USER"
deadline=$((SECONDS + ${DB_WAIT_SECONDS:-120}))
until ping_error=$(db_ping 2>&1); do
  ((SECONDS < deadline)) || die "could not connect: $ping_error"
  sleep 3
done

for script in "${scripts[@]}"; do
  log "running $DB_TYPE/$(basename "$script")"
  db_run_script "$script" || die "$(basename "$script") failed"
done

log "checking that '$DB_USER' can log in and create tables in '$DB_NAME'"
db_verify || die "'$DB_USER' cannot use '$DB_NAME'. If the user existed already, its password was left unchanged: make sure the application secret holds that password"

log "done"
