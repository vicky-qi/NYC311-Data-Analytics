#!/bin/bash
set -e

PROJECT_ROOT=$(pwd)

echo "Step 1: Download raw data from NYC Open Data..."
bash gcp/download_data.sh

echo "Step 2: Run Spark data transformation..."
bash spark/run_pipeline.sh

echo "Step 3: Upload processed data to cloud storage..."
bash gcp/upload_data.sh

echo "Step 4: Build Snowflake warehouse schema..."
bash snowflake/run_pipeline.sh

echo "Pipeline completed successfully!"
