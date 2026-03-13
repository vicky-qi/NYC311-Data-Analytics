# Spark Cleaning and Integration

This directory contains the PySpark job used to clean NYC 311 complaint data and join it with NYC PLUTO building data.

## Execution Environment

Spark was manually installed on a Google Cloud virtual machine (VM).  
The Spark job was executed from the VM terminal using `spark-submit`.

## Files

- `spark-job.py` – main PySpark cleaning and integration script
- `run_pipeline.sh` – script used to run the Spark pipeline

## Inputs

The Spark job expects three arguments:

1. path to raw NYC 311 complaint data
2. path to raw PLUTO building data
3. output path for cleaned parquet files

In our project, the job was run using the following local VM paths:

```text
~/nyc-311-pipeline/data/311_Service_Requests_from_2020_to_Present_20260218.csv
~/nyc-311-pipeline/data/pluto_25v4.csv
~/nyc-311-pipeline/output/
```

## Main Transformations

The Spark job performs the following steps:

- loads raw NYC 311 complaint data
- loads NYC PLUTO building data
- selects relevant fields and renames columns
- parses `created_date` and `closed_date` into timestamps
- filters complaint records from 2020 onward
- removes rows with missing BBL or missing coordinates
- standardizes borough values and keeps only the five NYC boroughs
- removes invalid complaint types such as `UNSPECIFIED` and test records
- deduplicates complaint records using `unique_key`
- joins complaint records with PLUTO building attributes on `BBL`
- writes cleaned output as parquet files

## Output

The cleaned joined parquet output is written to:

```text
~/nyc-311-pipeline/output/
```

## Run

To run the Spark pipeline from the VM terminal:

```bash
bash spark/run_pipeline.sh
```
