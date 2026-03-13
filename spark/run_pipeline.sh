#!/bin/bash
set -e

INPUT_311=~/team12/data/311_Service_Requests_from_2020_to_Present_20260218.csv
INPUT_PLUTO=~/team12/data/pluto_25v4.csv
OUTPUT_DIR=~/team12/output/

echo "Running Spark cleaning pipeline..."

spark-submit \
  --master local[*] \
  --driver-memory 10g \
  --executor-memory 10g \
  --conf "spark.sql.shuffle.partitions=4" \
  --conf "spark.sql.parquet.int96RebaseModeInWrite=LEGACY" \
  --conf "spark.sql.parquet.datetimeRebaseModeInWrite=LEGACY" \
  ~/team12/spark/spark-job.py \
  "$INPUT_311" \
  "$INPUT_PLUTO" \
  "$OUTPUT_DIR"

echo "Spark job completed successfully."
