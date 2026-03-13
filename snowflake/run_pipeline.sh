#!/bin/bash
set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "❄️ Running Snowflake warehouse pipeline..."

snowsql -c my_pipeline -f "$PROJECT_ROOT/snowflake/create_star_schema.sql"

echo "✅ Snowflake pipeline completed successfully."
