#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RAW_DIR="$PROJECT_ROOT/data/raw"

mkdir -p "$RAW_DIR"

FILE_311="$RAW_DIR/311_Service_Requests_from_2020_to_Present_20260218.csv"
FILE_PLUTO="$RAW_DIR/pluto_25v4.csv"

echo "Downloading raw datasets from GCP bucket..."

if [ ! -f "$FILE_311" ]; then
  gsutil cp gs://m405-project-data/311_Service_Requests_from_2020_to_Present_20260218.csv "$RAW_DIR/"
else
  echo "311 file already exists. Skipping download."
fi

if [ ! -f "$FILE_PLUTO" ]; then
  gsutil cp gs://m405-project-data/pluto_25v4.csv "$RAW_DIR/"
else
  echo "PLUTO file already exists. Skipping download."
fi

echo "Download completed."
