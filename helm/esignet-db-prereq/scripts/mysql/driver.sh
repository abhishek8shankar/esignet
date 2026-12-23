# shellcheck shell=bash
# MySQL adapter for db-prereq.sh. Uses the mysql client.

_mysql() { # <user> <password> [mysql args...]
  local user=$1 password=$2
  shift 2
  MYSQL_PWD="$password" mysql --no-defaults --protocol=TCP --connect-timeout=10 --batch \
    -h "$DB_HOST" -P "$DB_PORT" -u "$user" "$@"
}

db_ping() { _mysql "$DB_SU_USER" "$DB_SU_PASSWORD" -e 'SELECT 1' >/dev/null; }

# The mysql client has no script variables, so these placeholders are filled in here:
# {{DB_NAME}}, {{DB_NAME_PATTERN}} (for GRANT, where _ is a wildcard), {{DB_USER}} and
# {{DB_PASSWORD}} (escaped, to be used inside single quotes).
db_run_script() {
  local sql password
  password=${DB_PASSWORD//\\/\\\\}
  password=${password//\'/\'\'}
  sql=$(<"$1")
  sql=${sql//'{{DB_NAME}}'/"$DB_NAME"}
  sql=${sql//'{{DB_NAME_PATTERN}}'/"${DB_NAME//_/\\_}"}
  sql=${sql//'{{DB_USER}}'/"$DB_USER"}
  sql=${sql//'{{DB_PASSWORD}}'/"$password"}
  _mysql "$DB_SU_USER" "$DB_SU_PASSWORD" <<<"$sql"
}

db_verify() {
  _mysql "$DB_USER" "$DB_PASSWORD" "$DB_NAME" \
    -e 'CREATE TABLE IF NOT EXISTS db_prereq_check (id int); DROP TABLE db_prereq_check;'
}
