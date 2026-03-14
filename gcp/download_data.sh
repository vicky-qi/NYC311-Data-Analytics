#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
RAW_DIR="$PROJECT_ROOT/data/raw"

mkdir -p "$RAW_DIR"

echo "Downloading raw datasets into $RAW_DIR"

# TODO: replace with actual download commands
# curl -L "YOUR_311_URL" -o "$RAW_DIR/311.csv"
# curl -L "YOUR_PLUTO_URL" -o "$RAW_DIR/pluto.csv"

echo "Download step finished."
