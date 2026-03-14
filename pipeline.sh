#!/bin/bash
set -eu

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SNOWFLAKE_DIR="$PROJECT_ROOT/snowflake"

echo "❄️ Running Snowflake pipeline..."

echo "1) Creating schema objects..."
snowsql -c my_pipeline -f "$SNOWFLAKE_DIR/create_star_schema.sql"

echo "2) Loading raw data..."
snowsql -c my_pipeline -f "$SNOWFLAKE_DIR/load_raw_data.sql"

echo "3) Transforming raw data into dimensions/fact..."
snowsql -c my_pipeline -f "$SNOWFLAKE_DIR/transform_to_star.sql"

echo "4) Validating outputs..."
snowsql -c my_pipeline -f "$SNOWFLAKE_DIR/validate_counts.sql"

echo "✅ Snowflake pipeline completed successfully."
