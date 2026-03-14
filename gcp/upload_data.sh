#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROCESSED_DIR="$PROJECT_ROOT/data/processed"

echo "Uploading processed datasets to GCP..."

gsutil cp "$PROCESSED_DIR"/* gs://m405-project-data/output_cleaned/

echo "Upload completed."
