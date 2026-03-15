#!/bin/bash
# Download NYC PLUTO and 311 datasets from official URLs.
# Optionally upload raw files to GCP if GCS_BUCKET is set.
# Idempotent: skips download if raw files already exist (use FORCE=1 to re-download).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
RAW_DIR="${RAW_DIR:-$PROJECT_ROOT/data/raw}"

PLUTO_URL="https://s-media.nyc.gov/agencies/dcp/assets/files/zip/data-tools/bytes/pluto/nyc_pluto_25v4_csv.zip"
# NYC 311 API (SODA). For full dataset, set 311_API_URL with $limit if needed (e.g. ...query.csv?$limit=5000000)
API_311_URL="${311_API_URL:-https://data.cityofnewyork.us/api/v3/views/erm2-nwe9/query.csv}"

PLUTO_ZIP="$RAW_DIR/pluto_25v4.zip"
PLUTO_CSV="$RAW_DIR/pluto_25v4.csv"
FILE_311="$RAW_DIR/311_complaints.csv"

FORCE="${FORCE:-0}"
mkdir -p "$RAW_DIR"

# --- PLUTO ---
if [ "$FORCE" = "1" ] || [ ! -f "$PLUTO_CSV" ]; then
  echo "Downloading PLUTO dataset..."
  if [ "$FORCE" = "1" ] && [ -f "$PLUTO_ZIP" ]; then
    rm -f "$PLUTO_ZIP"
  fi
  if [ ! -f "$PLUTO_ZIP" ]; then
    wget -q -O "$PLUTO_ZIP" "$PLUTO_URL" || curl -sL -o "$PLUTO_ZIP" "$PLUTO_URL"
  fi
  echo "Extracting PLUTO CSV..."
  unzip -o -j "$PLUTO_ZIP" -d "$RAW_DIR"
  # Normalize name: zip may contain e.g. nyc_pluto_25v4.csv
  for f in "$RAW_DIR"/nyc_pluto*.csv "$RAW_DIR"/pluto*.csv; do
    [ -f "$f" ] && [ "$f" != "$PLUTO_CSV" ] && mv "$f" "$PLUTO_CSV" && break
  done
  if [ ! -f "$PLUTO_CSV" ]; then
    for f in "$RAW_DIR"/*.csv; do
      [ -f "$f" ] || continue
      case "$(basename "$f")" in
        pluto*|*pluto*) mv "$f" "$PLUTO_CSV"; break ;;
      esac
    done
  fi
  if [ ! -f "$PLUTO_CSV" ]; then
    echo "PLUTO: CSV not found inside zip. Leaving extracted files in $RAW_DIR"
    ls -la "$RAW_DIR"
  fi
else
  echo "PLUTO file already exists at $PLUTO_CSV. Skipping (set FORCE=1 to re-download)."
fi

# --- 311 ---
if [ "$FORCE" = "1" ] || [ ! -f "$FILE_311" ]; then
  echo "Downloading NYC 311 complaints dataset..."
  wget -q -O "$FILE_311" "$API_311_URL" || curl -sL -o "$FILE_311" "$API_311_URL"
  echo "311 download complete: $FILE_311"
else
  echo "311 file already exists at $FILE_311. Skipping (set FORCE=1 to re-download)."
fi

# --- Optional: upload raw to GCP ---
if [ -n "${GCS_BUCKET:-}" ]; then
  GCS_RAW_PREFIX="${GCS_RAW_PREFIX:-raw}"
  echo "Uploading raw data to gs://${GCS_BUCKET}/${GCS_RAW_PREFIX}/..."
  gsutil -m cp "$PLUTO_CSV" "gs://${GCS_BUCKET}/${GCS_RAW_PREFIX}/pluto_25v4.csv" 2>/dev/null || true
  gsutil -m cp "$FILE_311" "gs://${GCS_BUCKET}/${GCS_RAW_PREFIX}/311_complaints.csv" 2>/dev/null || true
  echo "Raw upload done (if gsutil succeeded)."
else
  echo "GCS_BUCKET not set. Skipping raw upload to GCP."
fi

echo "Download step complete."
