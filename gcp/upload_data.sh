#!/bin/bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUTPUT_DIR="$PROJECT_ROOT/data/processed/joined_output"

echo "Uploading processed parquet files to GCP..."

gsutil -m cp "$OUTPUT_DIR"/*.parquet gs://m405-project-data/output_cleaned/

echo "Upload completed."
