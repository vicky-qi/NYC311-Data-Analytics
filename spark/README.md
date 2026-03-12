# Spark Cleaning and Integration

This PySpark script cleans NYC 311 complaint data and joins it with NYC PLUTO building data.

## Inputs
- Raw NYC 311 complaint CSV
- Raw NYC PLUTO CSV

## Transformations
- Select relevant complaint and building fields
- Rename columns for analysis
- Parse `created_date` and `closed_date` into timestamps
- Keep complaint records from 2020 onward
- Remove rows with missing `bbl`, `latitude`, or `longitude`
- Standardize borough values and keep only the five NYC boroughs
- Remove invalid complaint types such as `UNSPECIFIED` and test records
- Deduplicate using `unique_key`
- Join complaints with PLUTO building attributes on `bbl`

## Output
- A cleaned joined parquet dataset for downstream Snowflake loading

## Example Run
```bash
spark-submit spark/clean_311_pluto.py <input_311> <input_pluto> <output_dir>
