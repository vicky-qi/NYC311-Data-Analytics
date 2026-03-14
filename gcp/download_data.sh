#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RAW_DIR="$PROJECT_ROOT/data/raw"

mkdir -p "$RAW_DIR"

echo "Downloading raw datasets from GCP bucket..."

gsutil cp gs://m405-project-data/complaints_full.csv "$RAW_DIR/"
gsutil cp gs://m405-project-data/pluto_25v4.csv "$RAW_DIR/"

echo "Download completed."
