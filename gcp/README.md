# GCP Data Storage

This directory documents how raw datasets are stored in Google Cloud Storage (GCS) for the NYC 311 analytics pipeline.

## Purpose

Google Cloud Storage is used as the central storage layer for raw and intermediate datasets before they are processed by Spark and loaded into Snowflake.

Pipeline architecture:

Raw Data → GCP Cloud Storage → Spark Cleaning → Snowflake Warehouse → Tableau Dashboard

---

## Storage Bucket

The project uses the following GCP bucket:

```
gs://m405-project-data/
```

---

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

NYC 311 complaint records containing:

- complaint type
- location
- timestamps
- complaint status

**pluto_25v4.csv**

NYC PLUTO dataset containing building-level attributes:

- BBL identifier
- building class
- land use
- year built
- number of floors
- building area

**output_cleaned/**

Contains the Spark-cleaned parquet outputs used for downstream analytics.

**final.db**

Database file used during the Snowflake loading stage of the pipeline.

---

## Upload Example

Example commands used to upload datasets to GCP:

```bash
gsutil cp 311_Service_Requests_from_2020.csv gs://m405-project-data/
gsutil cp pluto_25v4.csv gs://m405-project-data/
```

These files are then accessed by the Spark cleaning pipeline for processing.
