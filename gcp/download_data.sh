#!/bin/bash
set -e

echo "Downloading raw datasets from GCP bucket..."

mkdir -p ~/team12/data

gsutil cp gs://m405-project-data/311_Service_Requests_from_2020_to_Present_20260218.csv ~/team12/data/
gsutil cp gs://m405-project-data/pluto_25v4.csv ~/team12/data/

echo "Download complete."
ls ~/team12/data
