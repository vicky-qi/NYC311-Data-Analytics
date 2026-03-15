"""
Process NYC PLUTO building data: normalize types, drop invalid rows, select columns.
Output: pluto_clean.parquet (and optionally to GCP if GCS_BUCKET set).
"""
import os
import sys
from pyspark.sql import SparkSession
import pyspark.sql.functions as F

def main():
    raw_dir = os.environ.get("RAW_DIR", "data/raw")
    processed_dir = os.environ.get("PROCESSED_DIR", "data/processed")
    input_path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(raw_dir, "pluto_25v4.csv")
    output_path = sys.argv[2] if len(sys.argv) > 2 else os.path.join(processed_dir, "pluto_clean.parquet")

    spark = (
        SparkSession.builder
        .appName("NYC PLUTO Clean")
        .config("spark.sql.parquet.int96RebaseModeInWrite", "LEGACY")
        .config("spark.sql.parquet.datetimeRebaseModeInWrite", "LEGACY")
        .getOrCreate()
    )
    spark.sparkContext.setLogLevel("WARN")

    print(f"Loading PLUTO from {input_path}...")
    pluto = spark.read.csv(input_path, header=True, inferSchema=True)

    # Select and normalize types (PLUTO CSV uses lowercase column names)
    pluto = pluto.select(
        F.col("bbl").cast("long").alias("bbl"),
        F.col("zipcode").alias("building_zip"),
        F.col("bldgclass").alias("building_class"),
        F.col("landuse").cast("long").alias("land_use"),
        F.col("yearbuilt").cast("long").alias("year_built"),
        F.col("numfloors").cast("double").alias("num_floors"),
        F.col("unitsres").cast("long").alias("units_residential"),
        F.col("bldgarea").cast("long").alias("building_area"),
        F.col("ownername").alias("owner_name"),
        F.col("council").alias("council_district"),
    )

    # Drop invalid: null bbl
    pluto = pluto.filter(F.col("bbl").isNotNull())
    # Drop duplicate BBL (keep first)
    pluto = pluto.dropDuplicates(["bbl"])

    print(f"Writing to {output_path}...")
    pluto.write.mode("overwrite").parquet(output_path)
    count = pluto.count()
    print(f"Done. Rows written: {count:,}")

    # Optional: write to GCP
    gcs_bucket = os.environ.get("GCS_BUCKET")
    gcs_prefix = os.environ.get("GCS_PROCESSED_PREFIX", "processed")
    if gcs_bucket:
        gcs_path = f"gs://{gcs_bucket}/{gcs_prefix}/pluto_clean.parquet"
        print(f"Writing to GCP {gcs_path}...")
        pluto.write.mode("overwrite").parquet(gcs_path)

    spark.stop()

if __name__ == "__main__":
    main()
