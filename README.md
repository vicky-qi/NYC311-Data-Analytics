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
│   └── upload_processed_to_gcp.sh  # Optional: upload processed Parquet to GCS when GCS_BUCKET set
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

For very large 311 exports, set `311_API_URL` with a `$limit` or use the documented API pagination; see `scripts/download_data.sh`.

## Prerequisites

- Linux VM (e.g. GCP Ubuntu).
- (Optional) GCP project and bucket if you want to store raw/processed data in GCS.
- Snowflake account (warehouse, database, schema will be created by the pipeline).

## Credentials

Do **not** hardcode secrets. Use environment variables or a local `.env` file (do not commit `.env`).

**Snowflake (required for load):**

- `SNOWSQL_ACCOUNT` – Snowflake account identifier.
- `SNOWSQL_USER` – Snowflake user.
- `SNOWSQL_PWD` – Password.
- Optional: `SNOWSQL_ROLE` (default: `ACCOUNTADMIN`), `SNOWSQL_WAREHOUSE`, `SNOWSQL_DATABASE`, `SNOWSQL_SCHEMA`.

**GCP (optional, for raw/processed upload):**

- `GCP_PROJECT_ID` – Default project for gcloud/gsutil.
- `GCS_BUCKET` – If set, raw and/or processed Parquet can be uploaded to `gs://${GCS_BUCKET}/...`.
- Optional: `GCS_RAW_PREFIX`, `GCS_PROCESSED_PREFIX` (defaults: `raw`, `processed`).
- Authenticate via `gcloud auth login` and optionally `GOOGLE_APPLICATION_CREDENTIALS` for a service account.

Validate credentials:

```bash
./scripts/setup_credentials.sh
```

## How to run

**1. Clone and enter the repo**

```bash
git clone <repo-url>
cd team12
```

**2. One-time environment setup (fresh VM)**

```bash
./scripts/setup_environment.sh
# Log out/in or source ~/.bashrc so SPARK_HOME and snowsql are on PATH.
```

**3. Configure credentials**

Set Snowflake (and optionally GCP) env vars, or create a `.env` in the project root (see above). Then:

```bash
./scripts/setup_credentials.sh
```

**4. Run the full pipeline**

```bash
./pipeline.sh
```

Pipeline order: credentials check → download (PLUTO + 311) → Spark (process_pluto → process_311 → process_join) → optional GCP upload → Snowflake (create schema → create tables → stage Parquet → load_data).

**Optional: run steps manually**

- Download only: `./scripts/download_data.sh` (use `FORCE=1` to re-download).
- Spark only: run `spark-submit` for `process_pluto.py`, `process_311.py`, `process_join.py` with the same paths as in `pipeline.sh`.
- Snowflake only: ensure stage is populated (e.g. by running the PUT in `pipeline.sh`), then run `create_schema.sql`, `create_tables.sql`, `load_data.sql` via SnowSQL.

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

## Idempotency and security

- **Idempotent**: Download skips if raw files exist (`FORCE=1` to re-download). Spark overwrites Parquet. Snowflake uses `CREATE OR REPLACE` / `IF NOT EXISTS` and overwrite stage/copy where appropriate.
- **No hardcoded credentials**: All secrets and bucket names come from environment or config; see **Credentials** above.
