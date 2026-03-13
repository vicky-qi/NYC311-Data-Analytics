# Snowflake Data Modeling

This directory contains the Snowflake SQL and execution script used to load Spark-cleaned parquet output and organize it into an analysis-friendly dimensional schema.

## Purpose

After cleaning and joining NYC 311 complaint data with PLUTO building attributes in Spark, we load the resulting parquet output into Snowflake for downstream analytics and Tableau visualization.

## Files

- `create_star_schema.sql` – creates the dimensional schema and loads data from the Snowflake stage
- `run_pipeline.sh` – executes the Snowflake SQL pipeline using SnowSQL

## Tables

### DIM_PROPERTY
Stores building- and property-level attributes.

Key fields:
- `BBL_ID`
- `BOROUGH`
- `ZIP_CODE`
- `BUILDING_CLASS`
- `LAND_USE`
- `YEAR_BUILT`
- `NUM_FLOORS`
- `BUILDING_AREA`
- `OWNER_NAME`

### DIM_COMPLAINT
Stores complaint category metadata.

Key fields:
- `COMPLAINT_TYPE`
- `DESCRIPTOR`

### FACT_COMPLAINTS
Stores complaint-level event records.

Key fields:
- `UNIQUE_KEY`
- `BBL_ID`
- `DATE_ID`
- `COMPLAINT_TYPE`
- `STATUS`
- `LATITUDE`
- `LONGITUDE`

## Data Loading Logic

The Spark pipeline writes cleaned joined parquet output for downstream warehouse loading. Snowflake reads the parquet data through the following stage:

```text
@GCP_PARQUET_STAGE
```

The SQL pipeline then:

1. inserts distinct property records into `DIM_PROPERTY`
2. inserts distinct complaint categories into `DIM_COMPLAINT`
3. loads complaint event records into `FACT_COMPLAINTS`

## Output Use

These tables support downstream analysis and Tableau dashboards for:

- borough-level complaint counts
- complaint type distributions
- temporal trends
- building-age analysis
- spatial complaint mapping

## Run

To execute the Snowflake warehouse step:

```bash
bash snowflake/run_pipeline.sh
```

This step requires a valid SnowSQL connection profile (for example, `my_pipeline`) and access to the configured Snowflake stage.
