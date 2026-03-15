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

    # Select and rename to canonical names (NYC Open Data / 311 export columns)
    requests = requests.select(
        F.col("Unique Key").alias("unique_key"),
        F.col("Created Date").alias("created_date"),
        F.col("Closed Date").alias("closed_date"),
        F.col("Problem (formerly Complaint Type)").alias("complaint_type"),
        F.col("Problem Detail (formerly Descriptor)").alias("descriptor"),
        F.col("Incident Zip").alias("zip_code"),
        F.col("Borough").alias("borough"),
        F.col("BBL").cast("long").alias("bbl"),
        F.col("Community Board").alias("community_board"),
        F.col("Status").alias("status"),
        F.col("Latitude").alias("latitude"),
        F.col("Longitude").alias("longitude"),
    )

    # Parse dates (MM/dd/yyyy hh:mm:ss a is common for NYC 311 export)
    requests = (
        requests
        .withColumn("created_date", F.to_timestamp("created_date", "MM/dd/yyyy hh:mm:ss a"))
        .withColumn("closed_date", F.to_timestamp("closed_date", "MM/dd/yyyy hh:mm:ss a"))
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
