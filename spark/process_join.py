"""
Join cleaned PLUTO and 311 complaints on BBL; write joined.parquet for Snowflake load.
Reads pluto_clean.parquet and complaints_clean.parquet from PROCESSED_DIR.
"""
import os
import sys
from pyspark.sql import SparkSession

def main():
    processed_dir = os.environ.get("PROCESSED_DIR", "data/processed")
    pluto_path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(processed_dir, "pluto_clean.parquet")
    complaints_path = sys.argv[2] if len(sys.argv) > 2 else os.path.join(processed_dir, "complaints_clean.parquet")
    output_path = sys.argv[3] if len(sys.argv) > 3 else os.path.join(processed_dir, "joined.parquet")

    spark = (
        SparkSession.builder
        .appName("NYC 311 + PLUTO Join")
        .config("spark.sql.parquet.int96RebaseModeInWrite", "LEGACY")
        .config("spark.sql.parquet.datetimeRebaseModeInWrite", "LEGACY")
        .getOrCreate()
    )
    spark.sparkContext.setLogLevel("WARN")

    print(f"Loading {pluto_path} and {complaints_path}...")
    pluto = spark.read.parquet(pluto_path)
    complaints = spark.read.parquet(complaints_path)

    print("Joining on BBL (left)...")
    joined = complaints.join(pluto, on="bbl", how="left")

    print(f"Writing to {output_path}...")
    joined.write.mode("overwrite").parquet(output_path)
    count = joined.count()
    print(f"Done. Rows written: {count:,}")

    # Optional: write to GCP
    gcs_bucket = os.environ.get("GCS_BUCKET")
    gcs_prefix = os.environ.get("GCS_PROCESSED_PREFIX", "processed")
    if gcs_bucket:
        gcs_path = f"gs://{gcs_bucket}/{gcs_prefix}/joined.parquet"
        print(f"Writing to GCP {gcs_path}...")
        joined.write.mode("overwrite").parquet(gcs_path)

    spark.stop()

if __name__ == "__main__":
    main()
