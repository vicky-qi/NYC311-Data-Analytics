#!/bin/bash
# End-to-end NYC ETL pipeline: credentials check -> download -> Spark -> Snowflake.
# Run scripts/setup_environment.sh and scripts/setup_credentials.sh once before first run.
# Requires: SNOWSQL_ACCOUNT, SNOWSQL_USER, SNOWSQL_PWD (and optionally SNOWSQL_ROLE, GCS_BUCKET).
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")" && pwd)"
# So pipeline finds snowsql when run without sourcing .bashrc (e.g. SnowSQL in ~/bin)
[ -x "$HOME/bin/snowsql" ] && export PATH="$HOME/bin:$PATH"
RAW_DIR="${RAW_DIR:-$PROJECT_ROOT/data/raw}"
PROCESSED_DIR="${PROCESSED_DIR:-$PROJECT_ROOT/data/processed}"
JOINED_DIR="$PROJECT_ROOT/data/processed/joined.parquet"

# Optional: load env from project .env (do not commit secrets)
if [ -f "$PROJECT_ROOT/.env" ]; then
  set -a
  # shellcheck source=/dev/null
  source "$PROJECT_ROOT/.env"
  set +a
fi

export RAW_DIR
export PROCESSED_DIR

export SPARK_HOME="${SPARK_HOME:-$HOME/spark-3.4.1-bin-hadoop3}"
export PATH="$PATH:$SPARK_HOME/bin"
# Resolve JAVA_HOME: use existing env, or detect from 'java', or first existing JVM dir
if [ -z "${JAVA_HOME:-}" ] || [ ! -x "$JAVA_HOME/bin/java" ]; then
  if java_home=$(readlink -f "$(command -v java 2>/dev/null)" 2>/dev/null); then
    JAVA_HOME=$(dirname "$(dirname "$java_home")")
  elif [ -x "/usr/lib/jvm/default-java/bin/java" ]; then
    JAVA_HOME="/usr/lib/jvm/default-java"
  else
    for j in /usr/lib/jvm/java-*-openjdk* /usr/lib/jvm/java-*-amazon*; do
      [ -x "$j/bin/java" ] && JAVA_HOME=$j && break
    done
  fi
fi
export JAVA_HOME
if [ -z "${JAVA_HOME:-}" ] || [ ! -x "$JAVA_HOME/bin/java" ]; then
  echo "JAVA_HOME not set or no java found. Install a JDK (e.g. openjdk-17-jdk) and run scripts/setup_environment.sh." >&2
  exit 1
fi
# Use project venv for Spark driver/workers (so PySpark and deps are available)
if [ -d "$PROJECT_ROOT/.venv" ]; then
  export PYSPARK_PYTHON="$PROJECT_ROOT/.venv/bin/python"
  export PYSPARK_DRIVER_PYTHON="$PROJECT_ROOT/.venv/bin/python"
fi

SNOWSQL_ACCOUNT="${SNOWSQL_ACCOUNT:-}"
SNOWSQL_USER="${SNOWSQL_USER:-}"
SNOWSQL_PWD="${SNOWSQL_PWD:-}"
SNOWSQL_ROLE="${SNOWSQL_ROLE:-ACCOUNTADMIN}"
export SNOWSQL_ACCOUNT SNOWSQL_USER SNOWSQL_PWD SNOWSQL_ROLE

# --- Validate credentials (no interactive prompt)
if [ -z "$SNOWSQL_ACCOUNT" ] || [ -z "$SNOWSQL_USER" ] || [ -z "$SNOWSQL_PWD" ]; then
  echo "Missing Snowflake credentials. Set SNOWSQL_ACCOUNT, SNOWSQL_USER, SNOWSQL_PWD (e.g. in .env or export)."
  echo "Run: scripts/setup_credentials.sh to validate. Then re-run ./pipeline.sh"
  exit 1
fi

command -v spark-submit >/dev/null 2>&1 || { echo "spark-submit not found. Run scripts/setup_environment.sh first."; exit 1; }
command -v snowsql >/dev/null 2>&1 || { echo "snowsql not found. Run scripts/setup_environment.sh first."; exit 1; }

mkdir -p "$RAW_DIR"
mkdir -p "$PROCESSED_DIR"

echo "=== Step 1: Validate credentials ==="
bash "$PROJECT_ROOT/scripts/setup_credentials.sh"

echo "=== Step 2: Download raw data (NYC PLUTO + 311) ==="
bash "$PROJECT_ROOT/scripts/download_data.sh"

echo "=== Step 3: Spark processing (PLUTO -> 311 -> join) ==="
spark-submit \
  --master "local[*]" \
  --driver-memory 4g \
  --executor-memory 4g \
  --conf "spark.sql.shuffle.partitions=4" \
  --conf "spark.sql.parquet.int96RebaseModeInWrite=LEGACY" \
  --conf "spark.sql.parquet.datetimeRebaseModeInWrite=LEGACY" \
  "$PROJECT_ROOT/spark/process_pluto.py" \
  "$RAW_DIR/pluto_25v4.csv" \
  "$PROCESSED_DIR/pluto_clean.parquet"

spark-submit \
  --master "local[*]" \
  --driver-memory 4g \
  --executor-memory 4g \
  --conf "spark.sql.shuffle.partitions=4" \
  --conf "spark.sql.parquet.int96RebaseModeInWrite=LEGACY" \
  --conf "spark.sql.parquet.datetimeRebaseModeInWrite=LEGACY" \
  "$PROJECT_ROOT/spark/process_311.py" \
  "$RAW_DIR/311_complaints.csv" \
  "$PROCESSED_DIR/complaints_clean.parquet"

spark-submit \
  --master "local[*]" \
  --driver-memory 4g \
  --executor-memory 4g \
  --conf "spark.sql.shuffle.partitions=4" \
  --conf "spark.sql.parquet.int96RebaseModeInWrite=LEGACY" \
  --conf "spark.sql.parquet.datetimeRebaseModeInWrite=LEGACY" \
  "$PROJECT_ROOT/spark/process_join.py" \
  "$PROCESSED_DIR/pluto_clean.parquet" \
  "$PROCESSED_DIR/complaints_clean.parquet" \
  "$JOINED_DIR"

echo "=== Step 4: Upload processed Parquet to GCP (optional) ==="
if [ -n "${GCS_BUCKET:-}" ]; then
  GCS_PREFIX="${GCS_PROCESSED_PREFIX:-processed}"
  if command -v gsutil &>/dev/null; then
    gsutil -m cp "$PROCESSED_DIR/pluto_clean.parquet"/*.parquet "gs://${GCS_BUCKET}/${GCS_PREFIX}/pluto_clean/" 2>/dev/null || true
    gsutil -m cp "$PROCESSED_DIR/complaints_clean.parquet"/*.parquet "gs://${GCS_BUCKET}/${GCS_PREFIX}/complaints_clean/" 2>/dev/null || true
    gsutil -m cp "$JOINED_DIR"/*.parquet "gs://${GCS_BUCKET}/${GCS_PREFIX}/joined/" 2>/dev/null || true
    echo "GCP upload done."
  else
    echo "GCS_BUCKET set but gsutil not found. Skipping GCP upload."
  fi
else
  echo "GCS_BUCKET not set. Skipping GCP upload."
fi

echo "=== Step 5: Snowflake schema (create warehouse/database/schema first) ==="
snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -r "$SNOWSQL_ROLE" -f "$PROJECT_ROOT/snowflake/create_schema.sql"

echo "=== Step 6: Snowflake stage and PUT local Parquet ==="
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

echo "=== Step 7: Snowflake tables and load ==="
snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -r "$SNOWSQL_ROLE" -f "$PROJECT_ROOT/snowflake/create_tables.sql"
snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -r "$SNOWSQL_ROLE" -f "$PROJECT_ROOT/snowflake/load_data.sql"

echo "=== Pipeline completed successfully ==="
