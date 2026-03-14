#!/bin/bash
set -e

echo "===== Setting up environment ====="

# Update system
sudo apt update

echo "Installing Java..."
sudo apt install -y openjdk-11-jdk

echo "Installing Python..."
sudo apt install -y python3-pip

echo "Installing gsutil (Google Cloud SDK)..."
sudo apt install -y google-cloud-sdk || true

echo "Installing Spark..."
cd ~
wget https://archive.apache.org/dist/spark/spark-3.4.1/spark-3.4.1-bin-hadoop3.tgz
tar -xvzf spark-3.4.1-bin-hadoop3.tgz

echo "Setting Spark environment variables..."

echo 'export SPARK_HOME=$HOME/spark-3.4.1-bin-hadoop3' >> ~/.bashrc
echo 'export PATH=$PATH:$SPARK_HOME/bin' >> ~/.bashrc

source ~/.bashrc

echo "Installing SnowSQL..."

cd ~
wget https://sfc-repo.snowflakecomputing.com/snowsql/bootstrap/1.2/linux_x86_64/snowsql-1.2.32-linux_x86_64.bash
bash snowsql-1.2.32-linux_x86_64.bash

echo "Installing Python dependencies..."
pip3 install pandas pyarrow pyspark

echo "===== Environment setup complete ====="
