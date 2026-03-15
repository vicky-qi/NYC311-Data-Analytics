#!/bin/bash
echo "🛠️ [TEAM 12] STARTING ENVIRONMENT SETUP..."

# 1. Update System and Install Java (For Spark)
sudo apt-get update
sudo apt-get install -y default-jdk unzip wget

# 2. Install Spark 3.4.1
if [ ! -d "$HOME/spark-3.4.1-bin-hadoop3" ]; then
    echo "📥 Downloading Spark..."
    cd $HOME
    wget https://archive.apache.org/dist/spark/spark-3.4.1/spark-3.4.1-bin-hadoop3.tgz
    tar -xvzf spark-3.4.1-bin-hadoop3.tgz
    rm spark-3.4.1-bin-hadoop3.tgz 
fi

# 3. Install SnowSQL
if ! command -v snowsql &> /dev/null; then
    echo "📥 Installing SnowSQL..."
    cd $HOME
    curl -O https://sfc-repo.snowflakecomputing.com/snowsql/bootstrap/1.2/linux_x86_64/snowsql-1.2.31-linux_x86_64.bash
    bash snowsql-1.2.31-linux_x86_64.bash -b $HOME/bin
fi

echo "✅ [SUCCESS] All dependencies installed!"
echo "💡 Instructions: Now you can run './pipeline.sh' to start the process."


