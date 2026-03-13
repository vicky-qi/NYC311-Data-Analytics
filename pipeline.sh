#!/bin/bash
set -e

echo "===================================="
echo "NYC 311 Data Pipeline"
echo "===================================="

echo ""
echo "Step 1: Upload raw data to GCP storage"
bash gcp/upload_data.sh

echo ""
echo "Step 2: Run Spark cleaning pipeline on VM"
bash spark/run_pipeline.sh

echo ""
echo "Step 3: Load data into Snowflake warehouse..."
bash snowflake/run_pipeline.sh

echo ""
echo "===================================="
echo "Pipeline completed successfully!"
echo "Cleaned data and warehouse tables are ready."
echo "Open Tableau workbook to explore the dashboard."
echo "===================================="
