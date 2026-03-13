#!/bin/bash
set -e

echo "=== Step 1: Upload raw data to GCP ==="
bash gcp/upload_data.sh

echo "=== Step 2: Run Spark cleaning pipeline ==="
bash spark/run_pipeline.sh

echo "=== Step 3: Run Snowflake warehouse pipeline ==="
bash snowflake/run_pipeline.sh

echo "=== Pipeline finished successfully ==="
echo "Outputs are now ready for Tableau visualization."
