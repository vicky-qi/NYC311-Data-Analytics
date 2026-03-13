#!/bin/bash
set -e

# Resolve project root directory
PROJECT_ROOT="$(cd "$(dirname "$0")" && pwd)"

echo "===================================="
echo "NYC 311 Data Pipeline"
echo "===================================="

echo ""
echo "Step 1: Upload raw data to GCP storage"
bash "$PROJECT_ROOT/gcp/upload_data.sh"

echo ""
echo "Step 2: Run Spark cleaning pipeline"
bash "$PROJECT_ROOT/spark/run_pipeline.sh"

echo ""
echo "Step 3: Load data into Snowflake warehouse"
bash "$PROJECT_ROOT/snowflake/run_pipeline.sh"

echo ""
echo "===================================="
echo "Pipeline completed successfully!"
echo "Cleaned data and warehouse tables are ready."
echo "Open Tableau workbook to explore the dashboard."
echo "===================================="
