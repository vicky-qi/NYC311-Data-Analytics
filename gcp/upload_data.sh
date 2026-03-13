#!/bin/bash

# Upload raw datasets to GCP bucket

BUCKET="gs://m405-project-data"

echo "Uploading datasets to $BUCKET"

gsutil cp 311_Service_Requests_from_2020.csv $BUCKET/
gsutil cp pluto_25v4.csv $BUCKET/

echo "Upload complete"
