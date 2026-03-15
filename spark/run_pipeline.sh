#!/bin/bash
set -e

# Use glob to match the 311 CSV regardless of download date in filename
INPUT_311=$(ls ./data/311_Service_Requests*.csv | head -1)
INPUT_PLUTO=$(ls ./data/pluto*.csv | head -1)
OUTPUT_DIR="./output/"

echo "Running Spark cleaning pipeline..."

# Submit Spark job with relative paths
spark-submit \
  --master local[*] \
  --driver-memory 10g \
  --executor-memory 10g \
  "./spark/spark-job.py" \
  "$INPUT_311" \
  "$INPUT_PLUTO" \
  "$OUTPUT_DIR"

echo "Spark job completed successfully."
