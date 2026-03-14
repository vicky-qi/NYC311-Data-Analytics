#!/bin/bash
set -e

# --- 修改为相对路径，删除 ~/ ---
INPUT_311=$(ls ./data/311_Service_Requests*.csv | head -1)
INPUT_PLUTO=$(ls ./data/pluto*.csv | head -1)
OUTPUT_DIR="./output/"

echo "Running Spark cleaning pipeline..."

# --- 这里的 python 脚本路径也要改为相对路径 ---
spark-submit \
  --master local[*] \
  --driver-memory 10g \
  --executor-memory 10g \
  "./spark/spark-job.py" \
  "$INPUT_311" \
  "$INPUT_PLUTO" \
  "$OUTPUT_DIR"

echo "Spark job completed successfully."
