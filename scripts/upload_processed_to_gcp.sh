#!/bin/bash
# Upload processed Parquet (pluto_clean, complaints_clean, joined) to GCS.
# Optional: run standalone or from pipeline.sh when GCS_BUCKET is set.
# Requires: GCS_BUCKET; optional GCS_PROCESSED_PREFIX (default: processed).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROCESSED_DIR="${PROCESSED_DIR:-$PROJECT_ROOT/data/processed}"
JOINED_DIR="$PROJECT_ROOT/data/processed/joined.parquet"

if [ -z "${GCS_BUCKET:-}" ]; then
  echo "GCS_BUCKET not set. Skipping upload."
  exit 0
fi

command -v gsutil &>/dev/null || { echo "gsutil not found. Install Google Cloud SDK or set GCS_BUCKET only when needed."; exit 0; }

GCS_PREFIX="${GCS_PROCESSED_PREFIX:-processed}"
echo "Uploading processed Parquet to gs://${GCS_BUCKET}/${GCS_PREFIX}/..."
gsutil -m cp "$PROCESSED_DIR/pluto_clean.parquet"/*.parquet "gs://${GCS_BUCKET}/${GCS_PREFIX}/pluto_clean/" 2>/dev/null || true
gsutil -m cp "$PROCESSED_DIR/complaints_clean.parquet"/*.parquet "gs://${GCS_BUCKET}/${GCS_PREFIX}/complaints_clean/" 2>/dev/null || true
gsutil -m cp "$JOINED_DIR"/*.parquet "gs://${GCS_BUCKET}/${GCS_PREFIX}/joined/" 2>/dev/null || true
echo "Upload done."
