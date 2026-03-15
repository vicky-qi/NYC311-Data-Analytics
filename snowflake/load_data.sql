-- Load data from Parquet stage into analytical tables.
-- Run after create_tables.sql. Expects stage GCP_PARQUET_STAGE to be created
-- and populated (e.g. via PUT from pipeline.sh) with joined.parquet data.

USE ROLE ACCOUNTADMIN;
USE WAREHOUSE MSBA_PROJECT_WH;
USE DATABASE NYC_311_DB;
USE SCHEMA NYC_311_DB.URBAN_ANALYTICS;

-- Stage must exist and contain Parquet files (created in pipeline.sh before this script)
-- CREATE OR REPLACE STAGE is done in pipeline.sh so path/format are consistent

INSERT INTO DIM_PROPERTY
SELECT DISTINCT
    $1:bbl::NUMBER,
    $1:borough::TEXT,
    $1:building_zip::TEXT,
    $1:building_class::TEXT,
    $1:land_use::NUMBER,
    $1:year_built::NUMBER,
    $1:num_floors::REAL,
    $1:building_area::NUMBER,
    $1:owner_name::TEXT
FROM @NYC_311_DB.URBAN_ANALYTICS.GCP_PARQUET_STAGE
WHERE $1:bbl IS NOT NULL;

INSERT INTO DIM_COMPLAINT
SELECT DISTINCT
    $1:complaint_type::TEXT,
    $1:descriptor::TEXT
FROM @NYC_311_DB.URBAN_ANALYTICS.GCP_PARQUET_STAGE
WHERE $1:complaint_type IS NOT NULL;

COPY INTO FACT_COMPLAINTS
FROM (
  SELECT
    $1:unique_key::NUMBER,
    $1:bbl::NUMBER,
    TO_DATE(TO_TIMESTAMP_NTZ($1:created_date::TEXT)),
    $1:complaint_type::TEXT,
    $1:status::TEXT,
    $1:latitude::REAL,
    $1:longitude::REAL
  FROM @NYC_311_DB.URBAN_ANALYTICS.GCP_PARQUET_STAGE
);
