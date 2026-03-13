#!/bin/bash
set -e

INPUT_311=~/nyc-311-pipeline/data/311_Service_Requests_from_2020_to_Present_20260218.csv
INPUT_PLUTO=~/nyc-311-pipeline/data/pluto_25v4.csv
OUTPUT_DIR=~/nyc-311-pipeline/output/

echo "Running Spark cleaning pipeline..."

spark-submit \
  --master local[*] \
  --driver-memory 10g \
  --executor-memory 10g \
  --conf "spark.sql.shuffle.partitions=4" \
  --conf "spark.sql.parquet.int96RebaseModeInWrite=LEGACY" \
  --conf "spark.sql.parquet.datetimeRebaseModeInWrite=LEGACY" \
  ~/nyc-311-pipeline/spark/spark-job.py \
  "$INPUT_311" \
  "$INPUT_PLUTO" \
  "$OUTPUT_DIR"

echo "Spark job completed successfully."
