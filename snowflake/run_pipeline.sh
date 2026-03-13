#!/bin/bash
set -e

echo "❄️ Running Snowflake data warehouse pipeline..."

# Execute SQL script using SnowSQL
snowsql -c my_pipeline -f create_star_schema.sql

echo "✅ Snowflake tables created and data loaded successfully."
