#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")" && pwd)"

RAW_DIR="$PROJECT_ROOT/data/raw"
PROCESSED_DIR="$PROJECT_ROOT/data/processed/joined_output"

INPUT_311="$RAW_DIR/311_Service_Requests_from_2020_to_Present_20260218.csv"
INPUT_PLUTO="$RAW_DIR/pluto_25v4.csv"

export SPARK_HOME="${SPARK_HOME:-$HOME/spark-3.4.1-bin-hadoop3}"
export PATH="$PATH:$SPARK_HOME/bin"
export JAVA_HOME="${JAVA_HOME:-/usr/lib/jvm/default-java}"

SNOWSQL_ACCOUNT="${SNOWSQL_ACCOUNT:-}"
SNOWSQL_USER="${SNOWSQL_USER:-}"
SNOWSQL_PWD="${SNOWSQL_PWD:-}"
SNOWSQL_ROLE="${SNOWSQL_ROLE:-ACCOUNTADMIN}"

command -v gsutil >/dev/null 2>&1 || { echo "gsutil not found. Install Google Cloud CLI first."; exit 1; }
command -v spark-submit >/dev/null 2>&1 || { echo "spark-submit not found. Install Spark first."; exit 1; }
command -v snowsql >/dev/null 2>&1 || { echo "snowsql not found. Install SnowSQL first."; exit 1; }

if [ -z "$SNOWSQL_ACCOUNT" ] || [ -z "$SNOWSQL_USER" ] || [ -z "$SNOWSQL_PWD" ]; then
    echo "Enter Snowflake credentials:"
    read -p "Snowflake account: " SNOWSQL_ACCOUNT
    read -p "Snowflake user: " SNOWSQL_USER
    read -s -p "Snowflake password: " SNOWSQL_PWD
    echo
fi

mkdir -p "$RAW_DIR"
mkdir -p "$PROJECT_ROOT/data/processed"

echo "=== Step 1: Download raw data from GCP ==="
bash "$PROJECT_ROOT/gcp/download_data.sh"

echo "=== Step 2: Run Spark transformation ==="
spark-submit \
  --master local[*] \
  --driver-memory 10g \
  --executor-memory 10g \
  --conf "spark.sql.shuffle.partitions=4" \
  --conf "spark.sql.parquet.int96RebaseModeInWrite=LEGACY" \
  --conf "spark.sql.parquet.datetimeRebaseModeInWrite=LEGACY" \
  "$PROJECT_ROOT/spark/spark-job.py" \
  "$INPUT_311" \
  "$INPUT_PLUTO" \
  "$PROCESSED_DIR"

echo "=== Step 3: Upload processed parquet to GCP (artifact backup) ==="
bash "$PROJECT_ROOT/gcp/upload_data.sh"

echo "=== Step 4: Create Snowflake stage and upload parquet ==="
TMP_STAGE_SQL=$(mktemp /tmp/team12_stage_XXXX.sql)
cat > "$TMP_STAGE_SQL" <<EOF
USE ROLE $SNOWSQL_ROLE;
USE WAREHOUSE MSBA_PROJECT_WH;
USE DATABASE NYC_311_DB;
USE SCHEMA NYC_311_DB.URBAN_ANALYTICS;

CREATE OR REPLACE STAGE GCP_PARQUET_STAGE
FILE_FORMAT = (TYPE = PARQUET);

PUT file://$PROCESSED_DIR/*.parquet @GCP_PARQUET_STAGE AUTO_COMPRESS=FALSE OVERWRITE=TRUE;
EOF

snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -f "$TMP_STAGE_SQL"
rm -f "$TMP_STAGE_SQL"

echo "=== Step 5: Create Snowflake schema and load tables ==="
snowsql -a "$SNOWSQL_ACCOUNT" -u "$SNOWSQL_USER" -o exit_on_error=true -r "$SNOWSQL_ROLE" -f "$PROJECT_ROOT/snowflake/create_star_schema.sql"

echo "=== Pipeline completed successfully ==="
