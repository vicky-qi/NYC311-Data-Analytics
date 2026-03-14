#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROCESSED_DIR="$PROJECT_ROOT/data/processed"

echo "Uploading processed data from $PROCESSED_DIR"

# TODO: replace with actual upload commands
# gsutil cp "$PROCESSED_DIR"/* gs://your-bucket/path/

echo "Upload step finished."
