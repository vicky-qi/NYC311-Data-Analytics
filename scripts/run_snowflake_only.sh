#!/bin/bash
# Run only the Snowflake steps: schema, stage+PUT, tables, load.
# Use this when you already have data/processed/joined.parquet/ from a previous pipeline run.
# Requires: SNOWSQL_ACCOUNT, SNOWSQL_USER, SNOWSQL_PWD (optional: SNOWSQL_ROLE).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
JOINED_DIR="${JOINED_DIR:-$PROJECT_ROOT/data/processed/joined.parquet}"

if [ -f "$PROJECT_ROOT/.env" ]; then
  set -a
  # shellcheck source=/dev/null
  source "$PROJECT_ROOT/.env"
  set +a
fi

SNOWSQL_ACCOUNT="${SNOWSQL_ACCOUNT:-}"
SNOWSQL_USER="${SNOWSQL_USER:-}"
SNOWSQL_PWD="${SNOWSQL_PWD:-}"
SNOWSQL_ROLE="${SNOWSQL_ROLE:-ACCOUNTADMIN}"
export SNOWSQL_ACCOUNT SNOWSQL_USER SNOWSQL_PWD SNOWSQL_ROLE

if [ -z "$SNOWSQL_ACCOUNT" ] || [ -z "$SNOWSQL_USER" ] || [ -z "$SNOWSQL_PWD" ]; then
  echo "Set Snowflake credentials: SNOWSQL_ACCOUNT, SNOWSQL_USER, SNOWSQL_PWD (e.g. in .env)"
  exit 1
fi

if [ ! -d "$JOINED_DIR" ] || [ -z "$(ls -A "$JOINED_DIR"/*.parquet 2>/dev/null)" ]; then
  echo "No Parquet files at $JOINED_DIR"
  echo "Run the full pipeline once (./pipeline.sh) to generate data/processed/joined.parquet/, then re-run this script."
  exit 1
fi

command -v snowsql >/dev/null 2>&1 || { echo "snowsql not found. Run scripts/setup_environment.sh first."; exit 1; }

echo "=== 1. Create schema (warehouse / database / schema) ==="
snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -r "$SNOWSQL_ROLE" -f "$PROJECT_ROOT/snowflake/create_schema.sql"

echo "=== 2. Create stage and PUT local Parquet ==="
TMP_STAGE_SQL=$(mktemp /tmp/team12_stage_XXXX.sql)
cat > "$TMP_STAGE_SQL" <<EOF
USE ROLE $SNOWSQL_ROLE;
USE WAREHOUSE MSBA_PROJECT_WH;
USE DATABASE NYC_311_DB;
USE SCHEMA NYC_311_DB.URBAN_ANALYTICS;

CREATE OR REPLACE STAGE GCP_PARQUET_STAGE
FILE_FORMAT = (TYPE = PARQUET);

PUT file://$JOINED_DIR/*.parquet @GCP_PARQUET_STAGE AUTO_COMPRESS=FALSE OVERWRITE=TRUE;
EOF
snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -f "$TMP_STAGE_SQL"
rm -f "$TMP_STAGE_SQL"

echo "=== 3. Create tables and load data ==="
snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -r "$SNOWSQL_ROLE" -f "$PROJECT_ROOT/snowflake/create_tables.sql"
snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -r "$SNOWSQL_ROLE" -f "$PROJECT_ROOT/snowflake/load_data.sql"

echo "=== Snowflake-only run completed ==="
