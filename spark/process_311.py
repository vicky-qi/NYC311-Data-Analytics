"""
Process NYC 311 complaints: parse dates, filter valid rows, normalize, dedupe.
Output: complaints_clean.parquet (and optionally to GCP if GCS_BUCKET set).
"""
import os
import sys
from pyspark.sql import SparkSession
import pyspark.sql.functions as F

def main():
    raw_dir = os.environ.get("RAW_DIR", "data/raw")
    processed_dir = os.environ.get("PROCESSED_DIR", "data/processed")
    input_path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(raw_dir, "311_complaints.csv")
    output_path = sys.argv[2] if len(sys.argv) > 2 else os.path.join(processed_dir, "complaints_clean.parquet")

    spark = (
        SparkSession.builder
        .appName("NYC 311 Clean")
        .config("spark.sql.parquet.int96RebaseModeInWrite", "LEGACY")
        .config("spark.sql.parquet.datetimeRebaseModeInWrite", "LEGACY")
        .getOrCreate()
    )
    spark.sparkContext.setLogLevel("WARN")

    print(f"Loading 311 data from {input_path}...")
    requests = spark.read.csv(input_path, header=True, inferSchema=True)

    # NYC Open Data may return JSON error if unauthenticated; fail with clear message
    cols = [c for c in requests.columns]
    def _norm(c):
        return c.strip().lower().replace(" ", "_")
    col_lower = {_norm(c): c for c in cols}
    if not cols or "unique_key" not in col_lower:
        first_col = cols[0] if cols else "(none)"
        if first_col in ("code", "error", "message") or "{" in str(first_col):
            raise SystemExit(
                "311 file looks like an API error (JSON), not CSV. "
                "Set NYC_OPENDATA_APP_TOKEN in .env (get one at https://data.cityofnewyork.us/profile/edit/developer_settings), "
                "then run: FORCE=1 ./pipeline.sh"
            )
        raise SystemExit(f"311 CSV missing expected column (Unique Key / unique_key). Actual columns: {cols}")

    # Prefer API-style names (unique_key, created_date, ...), fall back to export names ("Unique Key", "Created Date", ...)
    def _col(*candidates):
        for c in candidates:
            key = c.strip().lower().replace(" ", "_")
            if key in col_lower:
                return F.col(col_lower[key])
            if c.strip() in cols:
                return F.col(c.strip())
        return None

    def pick(name, *candidates):
        c = _col(*candidates)
        return c.alias(name) if c is not None else F.lit(None).alias(name)

    requests = requests.select(
        pick("unique_key", "Unique Key", "unique_key"),
        pick("created_date", "Created Date", "created_date"),
        pick("closed_date", "Closed Date", "closed_date"),
        pick("complaint_type", "Problem (formerly Complaint Type)", "Complaint Type", "complaint_type"),
        pick("descriptor", "Problem Detail (formerly Descriptor)", "Descriptor", "descriptor"),
        pick("zip_code", "Incident Zip", "incident_zip"),
        pick("borough", "Borough", "borough"),
        pick("bbl", "BBL", "bbl"),
        pick("community_board", "Community Board", "community_board"),
        pick("status", "Status", "status"),
        pick("latitude", "Latitude", "latitude"),
        pick("longitude", "Longitude", "longitude"),
    )
    requests = requests.withColumn("bbl", F.col("bbl").cast("long"))

    # Parse dates: API often has ISO-ish format; export uses MM/dd/yyyy hh:mm:ss a
    requests = (
        requests
        .withColumn("created_date", F.coalesce(
            F.to_timestamp("created_date", "MM/dd/yyyy hh:mm:ss a"),
            F.to_timestamp("created_date", "yyyy-MM-dd HH:mm:ss"),
            F.to_timestamp("created_date", "yyyy-MM-dd'T'HH:mm:ss.SSS"),
            F.to_timestamp("created_date"),
        ))
        .withColumn("closed_date", F.coalesce(
            F.to_timestamp("closed_date", "MM/dd/yyyy hh:mm:ss a"),
            F.to_timestamp("closed_date", "yyyy-MM-dd HH:mm:ss"),
            F.to_timestamp("closed_date", "yyyy-MM-dd'T'HH:mm:ss.SSS"),
            F.to_timestamp("closed_date"),
        ))
    )

    # Filter: from 2020 onward
    requests = requests.filter(F.year("created_date") >= 2020)
    requests = requests.filter(
        F.col("bbl").isNotNull()
        & F.col("latitude").isNotNull()
        & F.col("longitude").isNotNull()
    )
    requests = requests.withColumn("borough", F.upper(F.trim(F.col("borough"))))
    requests = requests.filter(
        F.col("borough").isin(["MANHATTAN", "BROOKLYN", "QUEENS", "BRONX", "STATEN ISLAND"])
    )
    requests = requests.filter(
        F.col("complaint_type").isNotNull()
        & (F.upper(F.trim(F.col("complaint_type"))) != "UNSPECIFIED")
        & (~F.upper(F.trim(F.col("complaint_type"))).like("%TEST%"))
    )
    requests = requests.dropDuplicates(["unique_key"])

    print(f"Writing to {output_path}...")
    requests.write.mode("overwrite").parquet(output_path)
    count = requests.count()
    print(f"Done. Rows written: {count:,}")

    # Optional: write to GCP
    gcs_bucket = os.environ.get("GCS_BUCKET")
    gcs_prefix = os.environ.get("GCS_PROCESSED_PREFIX", "processed")
    if gcs_bucket:
        gcs_path = f"gs://{gcs_bucket}/{gcs_prefix}/complaints_clean.parquet"
        print(f"Writing to GCP {gcs_path}...")
        requests.write.mode("overwrite").parquet(gcs_path)

    spark.stop()

if __name__ == "__main__":
    main()
