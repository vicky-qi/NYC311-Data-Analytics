# NYC 311 Urban Infrastructure Stress & Quality-of-Life Analytics
# Team 12 — MSBA 405 Final Project

**Pipeline:** NYC 311 Service Requests (2020–Present) × NYC PLUTO Building Data → Apache Spark → Snowflake → Tableau

This pipeline ingests, cleans, joins, and loads NYC 311 complaint data with parcel-level building characteristics to power an interactive Tableau dashboard exploring urban infrastructure stress across NYC boroughs.

---

## Repository Structure

```
team12/
├── pipeline.sh              # Entry point — run this to execute the full pipeline
├── setup_env.sh             # One-time dependency installer (Java, Spark, SnowSQL)
├── spark/
│   ├── spark-job.py         # PySpark cleaning, joining, and output logic
│   └── run_pipeline.sh      # Spark-submit wrapper called by pipeline.sh
├── snowflake/
│   └── 405_Final_Project.sql  # Full Snowflake schema + COPY INTO + star schema logic
├── data/                    # ← Place your downloaded CSV files here (not committed)
│   └── .gitkeep
└── output/                  # Parquet output from Spark (auto-created, not committed)
```

---

## ⚠️ System Requirements

The NYC 311 dataset is approximately 14 GB and requires significant compute to process with Spark. **We strongly recommend running this pipeline on a cloud VM rather than a local laptop.**

We used Google Cloud Platform. You can spin up a suitable VM at [console.cloud.google.com](https://console.cloud.google.com). An `e2-standard-4` instance (4 vCPU, 16 GB RAM, 50 GB disk) running Ubuntu 22.04 LTS is sufficient and costs roughly $0.13/hour. Make sure to stop the instance when not in use.

To create the VM via the GCP console:
1. Go to **Compute Engine → VM Instances → Create Instance**
2. Machine type: `e2-standard-4`
3. Boot disk: Ubuntu 22.04 LTS, 200 GB
4. Allow HTTP/HTTPS traffic
5. Click **Create**, then SSH into it from the console

Once SSH'd into the VM, follow the steps below.

---

## Step 1: Clone the Repo

```bash
git clone https://github.com/Prof-Rosario-UCLA/team12.git
cd team12
```

Confirm you can see all the pipeline files before proceeding:

```bash
ls
```

You should see:

```
README.md  data  output  pipeline.sh  setup_env.sh  snowflake  spark
```

> ⚠️ All subsequent commands must be run from inside the `team12/` directory. If you see `bash: setup_env.sh: No such file or directory`, it means you forgot to `cd team12` first.

---

## Step 2: Install Dependencies

Run the setup script once to install Java, Apache Spark 3.4.1, and SnowSQL:

```bash
bash setup_env.sh
```

This works on Linux/Ubuntu. If you are on macOS or already have these installed, you can skip it or install manually:

- Java: `brew install openjdk`
- Spark 3.4.1: https://spark.apache.org/downloads.html
- SnowSQL: https://docs.snowflake.com/en/user-guide/snowsql-install-config

> ⚠️ After running `setup_env.sh`, reload your terminal session so SnowSQL is recognized:
> ```bash
> source ~/.profile
> ```
> Then verify it was installed correctly:
> ```bash
> which snowsql
> ```
> You should see `/home/<your-username>/bin/snowsql`. If you see `snowsql: command not found`, run `source ~/.profile` again before proceeding.

---

## Step 3: Download the Data

Run these commands from inside the `team12/` directory so the files land directly in `./data/`.

### Dataset 1 — NYC 311 Service Requests (2020–Present)

Source: [NYC Open Data — 311 Service Requests](https://data.cityofnewyork.us/Social-Services/311-Service-Requests/erm2-nwe9)

This URL always returns the most current data regardless of the date you download it:
```bash
curl -o ./data/311_Service_Requests_from_2020_to_Present.csv \
  "https://data.cityofnewyork.us/api/views/erm2-nwe9/rows.csv?accessType=DOWNLOAD"
```

> ⚠️ This file is approximately 12 GB. The download may take 20–40 minutes. Before downloading, confirm you have enough disk space with `df -h`.

### Dataset 2 — NYC PLUTO (Primary Land Use Tax Lot Output)

Source: [NYC Department of City Planning — PLUTO 25v4](https://nyc.gov/content/planning/pages/resources/datasets/mappluto-pluto-change)

Download the zip file, extract the CSV, and remove the zip and extra files:
```bash
curl -L -o ./data/pluto.zip \
  "https://s-media.nyc.gov/agencies/dcp/assets/files/zip/data-tools/bytes/pluto/nyc_pluto_25v4_csv.zip"

unzip ./data/pluto.zip -d ./data/

rm ./data/pluto.zip ./data/pluto_datadictionary.pdf ./data/pluto_readme.pdf
```

### Confirm both files are downloaded
```bash
ls -lh ./data/
```

You should see:
```
-rw-rw-r-- 1  12G  311_Service_Requests_from_2020_to_Present.csv
-rw-rw-rw- 1 368M  pluto_25v4.csv
```

---

## Step 4: Set Up Snowflake

You will need your own Snowflake account. Sign up for a free 30-day trial at:

**https://signup.snowflake.com/**

Once logged in, run the following **one-time setup SQL** in a Snowflake worksheet. This creates the warehouse, database, schema, and internal stage used to receive Parquet files:

```sql
USE ROLE ACCOUNTADMIN;

CREATE WAREHOUSE IF NOT EXISTS MSBA_PROJECT_WH
  WAREHOUSE_SIZE = 'X-SMALL'
  AUTO_SUSPEND = 60
  AUTO_RESUME = TRUE;

CREATE DATABASE IF NOT EXISTS NYC_311_DB;
USE DATABASE NYC_311_DB;
CREATE SCHEMA IF NOT EXISTS PUBLIC;
USE SCHEMA PUBLIC;

-- Internal stage to receive Parquet files uploaded by SnowSQL
CREATE OR REPLACE STAGE GCP_PARQUET_STAGE
  FILE_FORMAT = (TYPE = PARQUET USE_LOGICAL_TYPE = TRUE);
```

Your Snowflake **account identifier** looks like `xy12345.us-east-1` and can be found in your Snowflake URL: `https://xy12345.us-east-1.snowflakecomputing.com`.

---

## Step 5: Run the Pipeline

```bash
bash pipeline.sh
```

The pipeline will prompt you for your Snowflake credentials interactively:

```
Snowflake Account (e.g. xy12345.us-east-1): <your account>
Snowflake User: <your username>
Snowflake Password: <your password>
```

### What the pipeline does

1. **Spark:** Reads the 311 CSV and PLUTO CSV from `./data/`, cleans and filters both datasets, joins them on the shared `BBL` (tax lot identifier), and writes the result to `./output/` as Parquet files.
2. **Snowflake:** Uploads the Parquet files to the `GCP_PARQUET_STAGE` internal stage, then executes `snowflake/405_Final_Project.sql` which creates and populates three tables: `DIM_PROPERTY`, `DIM_COMPLAINT`, and `FACT_COMPLAINTS`.

A successful run prints:

```
✅ Step 1 Success!
######## Process complete.
```

---

## Step 6: View the Dashboard

The Tableau dashboard is published publicly:

🔗 https://public.tableau.com/app/profile/jiaxin.wu3581/viz/405finalprojectfinaledition/Dashboard1?publish=yes

The dashboard enables exploration of:
- Complaint hotspots by borough and neighborhood
- Seasonal patterns in complaint types (e.g., heating complaints in winter)
- Complaint frequency by building age, land use, and zoning class
- COVID-era vs. post-pandemic shifts in service demand

---

## All Code Files

| File | Purpose |
|------|---------|
| `pipeline.sh` | Master entry point — orchestrates Spark and Snowflake steps |
| `setup_env.sh` | Installs Java, Spark, and SnowSQL on a fresh Linux machine |
| `spark/spark-job.py` | PySpark job: loads, cleans, joins 311 + PLUTO, writes Parquet |
| `spark/run_pipeline.sh` | Calls `spark-submit` with the correct paths and memory settings |
| `snowflake/405_Final_Project.sql` | Full Snowflake DDL: drops/creates tables, inserts from stage |

---

## Notes

- Do not commit the `data/` or `output/` directories — both are in `.gitignore`.
- The Spark job requires at least 16 GB of available RAM due to the size of the 311 dataset.
- The pipeline is idempotent: `405_Final_Project.sql` uses `DROP TABLE IF EXISTS` before recreating all tables, so it is safe to re-run.
- If Spark fails, the pipeline exits before touching Snowflake (atomicity).
