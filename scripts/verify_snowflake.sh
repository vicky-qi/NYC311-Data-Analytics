#!/bin/bash
# Run verification queries against Snowflake (row counts, samples, summaries).
# Requires credentials in .env or SNOWSQL_ACCOUNT, SNOWSQL_USER, SNOWSQL_PWD.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

[ -f "$PROJECT_ROOT/.env" ] && set -a && source "$PROJECT_ROOT/.env" && set +a
SNOWSQL_ROLE="${SNOWSQL_ROLE:-ACCOUNTADMIN}"
export SNOWSQL_ACCOUNT SNOWSQL_USER SNOWSQL_PWD SNOWSQL_ROLE

if [ -z "${SNOWSQL_ACCOUNT:-}" ] || [ -z "${SNOWSQL_USER:-}" ] || [ -z "${SNOWSQL_PWD:-}" ]; then
  echo "Set SNOWSQL_ACCOUNT, SNOWSQL_USER, SNOWSQL_PWD (e.g. in .env)"
  exit 1
fi

snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -r "$SNOWSQL_ROLE" -f "$PROJECT_ROOT/snowflake/verify_load.sql"
