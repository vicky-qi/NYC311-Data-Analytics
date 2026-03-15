# GCP Data Storage

**Note:** The main pipeline now uses `scripts/download_data.sh` (download from NYC URLs) and uploads processed Parquet from `pipeline.sh` when `GCS_BUCKET` is set. The scripts in this directory (`download_data.sh`, `upload_data.sh`) are kept for reference but are no longer used by `pipeline.sh`. Prefer `scripts/` and root `README.md`.

---

This directory documents how raw datasets are stored in Google Cloud Storage (GCS) for the NYC 311 analytics pipeline.

## Purpose

Google Cloud Storage is used as the cloud storage layer for raw and intermediate datasets before they are processed by Spark and loaded into Snowflake.

Pipeline architecture:

Raw Data → GCP Cloud Storage → Spark Cleaning → Snowflake Warehouse → Tableau Dashboard

## Storage Bucket

The project uses the following GCP bucket:

```
gs://m405-project-data/
```

## Stored Files

The bucket contains the following datasets:

```
gs://m405-project-data/
│
├── 311_Service_Requests_from_2020.csv
├── pluto_25v4.csv
├── complaints_full.csv
├── final.db
└── output_cleaned/
```

### Dataset Descriptions

**311_Service_Requests_from_2020.csv**

NYC 311 complaint records containing complaint type, timestamps, location, and status.

**pluto_25v4.csv**

NYC PLUTO building data containing BBL, building class, land use, year built, and building area.

**output_cleaned/**

Spark-cleaned parquet outputs used for downstream analytics and Snowflake loading.

**final.db**

Intermediate database file used during the Snowflake loading stage of the pipeline.

## Uploading Data

To upload the raw datasets into GCS, run:

```bash
bash gcp/upload_data.sh
```

## Downstream Usage

Once uploaded to GCS, the datasets are read by the Spark cleaning pipeline, which standardizes complaint records, joins them with building attributes, and writes cleaned parquet outputs for downstream Snowflake modeling.
