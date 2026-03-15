#!/bin/bash

# --- 1. Automatically get current directory ---
PROJECT_ROOT=$(pwd)

# --- 2. Set up environment variables ---
export SPARK_HOME=$HOME/spark-3.4.1-bin-hadoop3
export PATH=$PATH:$SPARK_HOME/bin
export JAVA_HOME=/usr/lib/jvm/default-java

clear
echo "🚀 [TEAM 12] STARTING FULL AUTOMATED PIPELINE..."

# --- 3. Interactive credentials input ---
# If Snowflake password is not set in environment, prompt the user
if [ -z "$SNOWSQL_PWD" ]; then
    echo "🔒 Security: Please provide your Snowflake credentials."
    read -p "Snowflake Account (e.g. dtufqng-osb56416): " SNOW_ACCT
    read -p "Snowflake User: " SNOW_USER
    read -s -p "Snowflake Password: " SNOW_PASS
    echo ""
    export SNOWSQL_ACCOUNT=$SNOW_ACCT
    export SNOWSQL_USER=$SNOW_USER
    export SNOWSQL_PWD=$SNOW_PASS
fi

# --- 4. Run Step 1: Spark ---
echo "Step 1: Running PySpark Data Cleaning..."
bash $PROJECT_ROOT/spark/run_pipeline.sh

# --- 5. Atomicity check: stop pipeline if Spark fails ---
if [ $? -eq 0 ]; then
    echo "✅ Step 1 Success!"
else
    echo "❌ Step 1 Failed. Pipeline stopped."
    exit 1
fi

# --- 6. Run Step 2: Snowflake ---
echo "Step 2: Loading to Snowflake..."

# Write PUT command to a temp file (PUT cannot be run with -q flag)
TMPFILE=$(mktemp /tmp/put_cmd_XXXX.sql)
echo "USE DATABASE NYC_311_DB;"                                                          > $TMPFILE
echo "USE SCHEMA PUBLIC;"                                                               >> $TMPFILE
echo "PUT file://$PROJECT_ROOT/output/*.parquet @GCP_PARQUET_STAGE AUTO_COMPRESS=FALSE OVERWRITE=TRUE;" >> $TMPFILE

# Execute PUT to upload Parquet files to Snowflake internal stage
snowsql -a $SNOWSQL_ACCOUNT -u $SNOWSQL_USER -f "$TMPFILE"
rm -f $TMPFILE

# Execute DDL: drop/create tables and load data from stage
snowsql -a $SNOWSQL_ACCOUNT -u $SNOWSQL_USER -f "$PROJECT_ROOT/snowflake/405_Final_Project.sql"
