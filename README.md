# NYC ETL Pipeline

Reproducible end-to-end ETL pipeline for NYC open data: **PLUTO** (building/tax lot) and **311 complaints**. Raw data is downloaded from official URLs, cleaned and joined with Apache Spark, and loaded into Snowflake for analytics. Designed to run on a single GCP VM (or any Linux host) using bash orchestration.

## Project overview

- **Ingestion**: Download PLUTO (ZIP) and NYC 311 (CSV) from NYC open data; optionally upload raw files to GCP.
- **Processing**: PySpark cleans and normalizes each dataset, then joins complaints to properties on BBL; outputs are Parquet (local and optionally GCP).
- **Load**: Snowflake warehouse/database/schema and tables are created; Parquet is staged and loaded into a star schema (DIM_PROPERTY, DIM_COMPLAINT, FACT_COMPLAINTS).

## Architecture

```mermaid
flowchart LR
  subgraph ingest [Ingestion]
    A[PLUTO ZIP URL]
    B[311 API CSV]
    C[download_data.sh]
    A --> C
    B --> C
    C --> D[data/raw]
    C --> E[GCP raw optional]
  end

  subgraph spark [Spark]
    D --> F[process_pluto.py]
    D --> G[process_311.py]
    F --> H[pluto_clean.parquet]
    G --> I[complaints_clean.parquet]
    H --> J[process_join.py]
    I --> J
    J --> K[joined.parquet]
  end

  subgraph storage [Storage]
    H --> L[data/processed]
    I --> L
    K --> L
    L --> M[GCP Parquet optional]
  end

  subgraph snowflake [Snowflake]
    M --> N[Stage]
    L --> N
    N --> O[create_schema.sql]
    O --> P[create_tables.sql]
    P --> Q[load_data.sql]
    Q --> R[Analytical tables]
  end
```

## Repository structure

```
project-root
├── scripts
│   ├── setup_environment.sh   # Install Java, Python, Spark, SnowSQL, deps
│   ├── setup_credentials.sh   # Validate GCP + Snowflake (env or config)
│   ├── download_data.sh       # Download PLUTO + 311 from NYC URLs; optional GCP upload
│   ├── upload_processed_to_gcp.sh  # Optional: upload processed Parquet to GCS when GCS_BUCKET set
│   └── run_snowflake_only.sh       # Run only Snowflake (schema, stage, tables, load); needs joined.parquet
├── spark
│   ├── process_pluto.py      # Clean PLUTO -> pluto_clean.parquet
│   ├── process_311.py        # Clean 311 -> complaints_clean.parquet
│   └── process_join.py       # Join on BBL -> joined.parquet
├── snowflake
│   ├── create_schema.sql    # Warehouse, database, schema
│   ├── create_tables.sql    # DIM_* and FACT_* tables
│   └── load_data.sql        # Load from stage into tables
├── pipeline.sh              # Run full pipeline (credentials -> download -> Spark -> Snowflake)
├── requirements.txt
└── README.md
```

## Datasets

| Dataset | Description | Source |
|--------|-------------|--------|
| **PLUTO** | Primary Land Use Tax Lot Output: building and tax lot attributes (BBL, zip, building class, land use, year built, floors, area, owner, etc.). | [NYC DCP PLUTO](https://s-media.nyc.gov/agencies/dcp/assets/files/zip/data-tools/bytes/pluto/nyc_pluto_25v4_csv.zip) |
| **311** | NYC 311 service requests: complaint type, descriptor, created/closed date, borough, BBL, zip, status, lat/lon. | [NYC Open Data 311](https://data.cityofnewyork.us/api/v3/views/erm2-nwe9/query.csv) |

For very large 311 exports, set `NYC_311_API_URL` with a `$limit` or use the documented API pagination; see `scripts/download_data.sh`.

## Prerequisites

Before you begin, ensure you have:

| Requirement | Notes |
|-------------|--------|
| **GitHub account and token** | A [GitHub](https://github.com) account and a [personal access token](https://github.com/settings/tokens) (or SSH key) for cloning the repository. Use the token as password when `git clone` prompts, or configure SSH. |
| **Linux** | A Linux VM (e.g. [Create a Linux VM on GCP](https://cloud.google.com/compute/docs/quickstart-linux)) or any Linux host with bash. |
| **Snowflake account** | Free trial at [snowflake.com](https://www.snowflake.com). The pipeline will create warehouse/database/schema for you. |
| **NYC Open Data account** | Free; needed to obtain an app token for the 311 API. |
| **GCP (optional)** | Only if you want to store raw/processed data in Google Cloud Storage; otherwise leave `GCS_BUCKET` unset. |

---

## Step-by-step setup and run

Follow these steps in order. Steps 1–3 are one-time; step 4 is each time you run the pipeline.

### Step 1: Clone the repository and prepare scripts
0. If Git is not installed, run:
   ```
   sudo apt update
   sudo apt install git -y 
   ```
2. Clone the repo and go into the project directory:
   ```bash
   git clone https://github.com/Prof-Rosario-UCLA/team12.git
   cd team12
   ```
3. Ensure the main pipeline and scripts are executable (if they are not already):
   ```bash
   chmod +x pipeline.sh
   chmod +x scripts/*.sh
   ```

### Step 2: One-time environment setup (fresh machine)

Run this **once** on a new VM or machine. It installs Java, Python 3, Apache Spark, SnowSQL, and Python dependencies.

1. Run the setup script:
   ```bash
   ./scripts/setup_environment.sh
   ```
2. **Important:** So that `spark-submit` and `snowsql` are on your `PATH`, either:
   - **Option A:** Log out and log back in, or open a new terminal; or  
   - **Option B:** Run:
     ```bash
     source ~/.bashrc
     ```
3. Verify the tools are available:
   ```bash
   which spark-submit   # should print path to spark-submit
   which snowsql        # should print path to snowsql (e.g. ~/bin/snowsql)
   ```
   If either is missing, run `source ~/.bashrc` again or ensure `~/bin` (SnowSQL’s default install dir) is on your `PATH`.

### Step 3: Configure credentials (one-time per environment)

Do **not** commit secrets. Use a local `.env` file in the project root (`.env` is in `.gitignore`).

**3a. Create your `.env` from the sample**

```bash
cp .env.sample .env
```

**3b. Edit `.env` and set these required variables:

```bash
nano .env
```

Move around the file using arrow keys and type in the secrets. CTRL + X to exit.

| Variable | Where to get it | Example |
|----------|-----------------|--------|
| `SNOWSQL_ACCOUNT` | Snowflake: account identifier (e.g. `xy12345.us-east-1` from the Snowflake URL). | `xy12345.us-east-1` |
| `SNOWSQL_USER` | Your Snowflake username. | `jane_smith` |
| `SNOWSQL_PWD` | Your Snowflake password. | (your password) |
| `NYC_OPENDATA_APP_TOKEN` | [NYC Open Data → Developer Settings](https://data.cityofnewyork.us/profile/edit/developer_settings): create an app and copy the **App Token**. The 311 API requires this; without it the download returns JSON instead of CSV. | `abc123...` |

**Optional Snowflake variables** (defaults are fine for this project):

- `SNOWSQL_ROLE` – default: `ACCOUNTADMIN`
- `SNOWSQL_WAREHOUSE`, `SNOWSQL_DATABASE`, `SNOWSQL_SCHEMA` – used if you override defaults

**Optional GCP variables** (only if you want to upload raw/processed data to GCS):

- `GCP_PROJECT_ID` – your GCP project ID  
- `GCS_BUCKET` – bucket name (e.g. `my-nyc-etl-bucket`)  
- `GCS_RAW_PREFIX`, `GCS_PROCESSED_PREFIX` – default to `raw` and `processed`

If using GCP, authenticate with `gcloud auth login` (or set `GOOGLE_APPLICATION_CREDENTIALS` for a service account).

**3c. Validate credentials**

From the project root:

```bash
./scripts/setup_credentials.sh
```

You should see “Credentials validation passed.” If Snowflake or NYC Open Data is missing, the script will report what to set; fix `.env` and run the script again.

### Step 4: Run the full pipeline

From the project root:

```bash
./pipeline.sh
```

The pipeline does the following in order:

| # | Step | What happens |
|---|------|----------------|
| 1 | Validate credentials | Runs `setup_credentials.sh` again; exits if Snowflake or required env vars are missing. |
| 2 | Download raw data | Downloads PLUTO (ZIP → CSV) and 311 (CSV) into `data/raw/`. Skips if files exist; use `FORCE=1 ./pipeline.sh` to re-download. |
| 3 | Spark processing | Runs `process_pluto.py` → `process_311.py` → `process_join.py`; writes Parquet under `data/processed/`. |
| 4 | GCP upload (optional) | If `GCS_BUCKET` is set, uploads processed Parquet to GCS; otherwise skipped. |
| 5 | Snowflake schema | Creates warehouse `MSBA_PROJECT_WH`, database `NYC_311_DB`, schema `URBAN_ANALYTICS` (if not exists). |
| 6 | Snowflake stage & PUT | Creates stage and uploads `data/processed/joined.parquet/*.parquet` into it. |
| 7 | Snowflake tables & load | Creates `DIM_PROPERTY`, `DIM_COMPLAINT`, `FACT_COMPLAINTS` and loads data from the stage. |

When it finishes, you should see: `=== Pipeline completed successfully ===`.

---

## Running individual steps (optional)

If you want to run only part of the pipeline:

| Goal | Command | Notes |
|------|---------|--------|
| **Download only** | `./scripts/download_data.sh` | Use `FORCE=1 ./scripts/download_data.sh` to re-download and overwrite. |
| **Spark only** | Run the same `spark-submit` commands as in `pipeline.sh` (see `pipeline.sh` for exact args and paths). | Ensures `RAW_DIR` and `PROCESSED_DIR` match. |
| **Snowflake only** | `./scripts/run_snowflake_only.sh` | Requires `data/processed/joined.parquet/` from a previous run; uses `.env` for Snowflake. |

**Quick reference (after one-time setup):**

```bash
cd team12
source .env 2>/dev/null || true   # if you prefer exporting .env manually
./scripts/setup_credentials.sh    # optional check
./pipeline.sh
```

## Expected outputs in Snowflake

After a successful run you will have:

- **Warehouse**: `MSBA_PROJECT_WH` (created if not exists).
- **Database**: `NYC_311_DB`.
- **Schema**: `NYC_311_DB.URBAN_ANALYTICS`.

**Tables:**

| Table | Description |
|-------|-------------|
| `DIM_PROPERTY` | One row per BBL: BBL_ID, BOROUGH, ZIP_CODE, BUILDING_CLASS, LAND_USE, YEAR_BUILT, NUM_FLOORS, BUILDING_AREA, OWNER_NAME. |
| `DIM_COMPLAINT` | One row per complaint type: COMPLAINT_TYPE, DESCRIPTOR. |
| `FACT_COMPLAINTS` | One row per 311 complaint: UNIQUE_KEY, BBL_ID, DATE_ID, COMPLAINT_TYPE, STATUS, LATITUDE, LONGITUDE (BBL links to DIM_PROPERTY). |

These support analytics and dashboards (e.g. borough-level counts, complaint type distribution, time trends, building-age analysis).

## Verifying the result

After **Step 4** (or a Snowflake-only run) completes, confirm that data landed in Snowflake:

1. **Run the verification script** (reads credentials from `.env`):
   ```bash
   ./scripts/verify_snowflake.sh
   ```
   This executes [snowflake/verify_load.sql](snowflake/verify_load.sql), which prints table row counts, a sample of `FACT_COMPLAINTS`, complaints by borough, and top complaint types.

2. **Check the script output:**
   - `DIM_PROPERTY`: row count > 0 (distinct properties).
   - `DIM_COMPLAINT`: row count > 0 (distinct complaint types).
   - `FACT_COMPLAINTS`: row count > 0 (one row per complaint), with sensible `DATE_ID`, `COMPLAINT_TYPE`, and `STATUS`.

3. **Optional – Snowflake UI:** In the Snowflake web interface: **Databases** → `NYC_311_DB` → **URBAN_ANALYTICS** → run `SELECT * FROM FACT_COMPLAINTS LIMIT 10` (or any query from `verify_load.sql`).

## Troubleshooting

| Issue | What to do |
|-------|------------|
| `spark-submit not found` or `snowsql not found` | Run `./scripts/setup_environment.sh`, then `source ~/.bashrc` or log out and back in. Ensure `SPARK_HOME/bin` and `~/bin` (or SnowSQL install dir) are on `PATH`. |
| `Missing Snowflake credentials` | Set `SNOWSQL_ACCOUNT`, `SNOWSQL_USER`, `SNOWSQL_PWD` in `.env` (or export them). Run `./scripts/setup_credentials.sh` to validate. |
| 311 download returns JSON error or empty CSV | The 311 API requires an app token. Get one at [NYC Open Data Developer Settings](https://data.cityofnewyork.us/profile/edit/developer_settings), set `NYC_OPENDATA_APP_TOKEN` in `.env`, then run `FORCE=1 ./scripts/download_data.sh` (or `FORCE=1 ./pipeline.sh`). |
| PLUTO or 311 download fails | Check network and URLs. For 311, you can set `NYC_311_API_URL` with a `$limit` (see `scripts/download_data.sh`). |
| `No Parquet files at .../joined.parquet` when using `run_snowflake_only.sh` | Run the full pipeline once: `./pipeline.sh`. That produces `data/processed/joined.parquet/`. |
| Snowflake “object does not exist” or permission errors | Ensure your Snowflake user/role can create warehouse, database, and schema; `SNOWSQL_ROLE=ACCOUNTADMIN` is typically sufficient. |

## Idempotency and security

- **Idempotent**: Download skips if raw files exist (`FORCE=1` to re-download). Spark overwrites Parquet. Snowflake uses `CREATE OR REPLACE` / `IF NOT EXISTS` and overwrite stage/copy where appropriate.
- **No hardcoded credentials**: All secrets and bucket names come from environment or config; see **Credentials** above.
