#!/bin/bash
# Configure and validate credentials for Snowflake.
# Reads from environment variables or config; never hardcodes secrets.
# Usage: export required env vars (see below) then run this script.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Optional: load .env from project root (do not commit .env with secrets)
if [ -f "$PROJECT_ROOT/.env" ]; then
  set -a
  # shellcheck source=/dev/null
  source "$PROJECT_ROOT/.env"
  set +a
fi

FAILED=0

# --- Snowflake ---
echo "Checking Snowflake credentials..."
SNOWSQL_ACCOUNT="${SNOWSQL_ACCOUNT:-}"
SNOWSQL_USER="${SNOWSQL_USER:-}"
SNOWSQL_PWD="${SNOWSQL_PWD:-}"
SNOWSQL_ROLE="${SNOWSQL_ROLE:-ACCOUNTADMIN}"

if [ -n "$SNOWSQL_ACCOUNT" ] && [ -n "$SNOWSQL_USER" ] && [ -n "$SNOWSQL_PWD" ]; then
  echo "  Snowflake: Required env vars set (SNOWSQL_ACCOUNT, SNOWSQL_USER, SNOWSQL_PWD)."
else
  echo "  Snowflake: Missing required env vars. Set SNOWSQL_ACCOUNT, SNOWSQL_USER, SNOWSQL_PWD (and optionally SNOWSQL_ROLE, SNOWSQL_WAREHOUSE, SNOWSQL_DATABASE, SNOWSQL_SCHEMA)."
  echo "  Alternatively configure SnowSQL config file (e.g. ~/.snowflake/connections.toml). See README."
  FAILED=1
fi

if [ $FAILED -eq 1 ]; then
  echo "Credentials validation failed. Fix the issues above and re-run."
  exit 1
fi

echo "Credentials validation passed."
