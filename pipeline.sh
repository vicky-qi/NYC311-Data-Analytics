#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")" && pwd)"

echo "=== Step 1: Download raw data from GCP ==="
bash "$PROJECT_ROOT/gcp/download_data.sh"

echo "=== Step 2: Run Spark transformation ==="
python3 "$PROJECT_ROOT/spark/spark-job.py"

echo "=== Step 3: Upload processed data to stage / storage ==="
bash "$PROJECT_ROOT/gcp/upload_data.sh"

echo "=== Step 4: Create Snowflake schema ==="
snowsql -c my_pipeline -f "$PROJECT_ROOT/snowflake/create_star_schema.sql"

echo "=== Pipeline completed successfully ==="
