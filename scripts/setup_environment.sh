#!/bin/bash
# Setup script for NYC ETL pipeline - run on a fresh Linux VM.
# Idempotent: skips existing installs where possible.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "===== Setting up environment for NYC ETL pipeline ====="

# System packages
echo "Installing system packages..."
sudo apt-get update -qq
sudo apt-get install -y openjdk-11-jdk python3-pip unzip curl wget

# Google Cloud SDK (idempotent)
if ! command -v gsutil &>/dev/null; then
  echo "Installing Google Cloud SDK..."
  sudo apt-get install -y google-cloud-sdk 2>/dev/null || {
    echo "Install google-cloud-sdk manually if GCP upload is needed: https://cloud.google.com/sdk/docs/install"
  }
else
  echo "gsutil already installed. Skipping."
fi

# Spark (idempotent)
SPARK_VERSION="3.4.1"
SPARK_DIR="$HOME/spark-${SPARK_VERSION}-bin-hadoop3"
if [ ! -d "$SPARK_DIR" ]; then
  echo "Installing Apache Spark ${SPARK_VERSION}..."
  cd "$HOME"
  wget -q "https://archive.apache.org/dist/spark/spark-${SPARK_VERSION}/spark-${SPARK_VERSION}-bin-hadoop3.tgz"
  tar -xzf "spark-${SPARK_VERSION}-bin-hadoop3.tgz"
  rm -f "spark-${SPARK_VERSION}-bin-hadoop3.tgz"
  echo "Spark installed at $SPARK_DIR"
else
  echo "Spark already installed at $SPARK_DIR. Skipping."
fi

# Spark env in .bashrc (append only if not present)
if ! grep -q 'SPARK_HOME.*spark-3.4' ~/.bashrc 2>/dev/null; then
  echo "export SPARK_HOME=\"\$HOME/spark-${SPARK_VERSION}-bin-hadoop3\"" >> ~/.bashrc
  echo 'export PATH="$PATH:$SPARK_HOME/bin"' >> ~/.bashrc
fi
export SPARK_HOME="${SPARK_HOME:-$SPARK_DIR}"
export PATH="$PATH:$SPARK_HOME/bin"
export JAVA_HOME="${JAVA_HOME:-$(dirname $(dirname $(readlink -f $(which javac 2>/dev/null) 2>/dev/null) 2>/dev/null) 2>/dev/null)}"
if [ -z "${JAVA_HOME:-}" ]; then
  JAVA_HOME="/usr/lib/jvm/default-java"
fi
export JAVA_HOME

# SnowSQL (idempotent)
if ! command -v snowsql &>/dev/null; then
  echo "Installing SnowSQL..."
  cd "$HOME"
  SNOWSQL_INSTALLER="snowsql-1.2.32-linux_x86_64.bash"
  if [ ! -f "$SNOWSQL_INSTALLER" ]; then
    wget -q "https://sfc-repo.snowflakecomputing.com/snowsql/bootstrap/1.2/linux_x86_64/${SNOWSQL_INSTALLER}"
  fi
  bash "$SNOWSQL_INSTALLER"
  echo "SnowSQL installed. Ensure ~/bin (or install dir) is on PATH."
else
  echo "SnowSQL already installed. Skipping."
fi

# Python dependencies from project requirements.txt
echo "Installing Python dependencies from requirements.txt..."
pip3 install --user -r "$PROJECT_ROOT/requirements.txt" || pip3 install -r "$PROJECT_ROOT/requirements.txt"

echo "===== Environment setup complete ====="
echo "Next: run scripts/setup_credentials.sh to configure GCP and Snowflake (env vars or config)."
echo "Then: ./pipeline.sh to run the full pipeline."
