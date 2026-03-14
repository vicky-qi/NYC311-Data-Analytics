#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")" && pwd)"

INPUT_311="$PROJECT_ROOT/data/raw/311_Service_Requests_from_2020_to_Present_20260218.csv"
INPUT_PLUTO="$PROJECT_ROOT/data/raw/pluto_25v4.csv"
OUTPUT_DIR="$PROJECT_ROOT/data/processed/joined_output"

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
  "$OUTPUT_DIR"

echo "=== Step 3: Upload processed data ==="
bash "$PROJECT_ROOT/gcp/upload_data.sh"

echo "=== Step 4: Create Snowflake schema ==="
snowsql -c my_pipeline -f "$PROJECT_ROOT/snowflake/create_star_schema.sql"

echo "=== Pipeline completed successfully ==="
