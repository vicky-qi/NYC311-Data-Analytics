#!/bin/bash
set -e

echo "❄️ Running Snowflake warehouse pipeline..."

snowsql -c my_pipeline -f snowflake/create_star_schema.sql

echo "✅ Snowflake pipeline completed successfully."
