#!/bin/bash
#
# Quick-run script for Knowledge-Graph-RAG demo (Linux/Mac)
#
# Starts Neo4j (if not running), activates the virtual environment,
# and runs the demo.py script.
#
# Run setup.sh first if you haven't set up the environment yet.
#

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
GRAY='\033[0;90m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo ""
echo -e "${CYAN}============================================================${NC}"
echo -e "${CYAN}  Knowledge-Graph-RAG - Quick Run (Linux/Mac)${NC}"
echo -e "${CYAN}============================================================${NC}"
echo ""

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check if virtual environment exists
VENV_PATH="$SCRIPT_DIR/knowgraphvenv"
if [ ! -d "$VENV_PATH" ]; then
    echo -e "${RED}[ERROR] Virtual environment not found!${NC}"
    echo -e "${YELLOW}Please run setup.sh first to set up the environment.${NC}"
    exit 1
fi

# Check if .env file exists
ENV_FILE="$SCRIPT_DIR/.env"
if [ ! -f "$ENV_FILE" ]; then
    echo -e "${RED}[ERROR] .env file not found!${NC}"
    echo -e "${YELLOW}Please run setup.sh first to set up the environment.${NC}"
    exit 1
fi

# Check if API key is configured
if grep -q "OPENAI_API_KEY=your_openai_api_key_here" "$ENV_FILE"; then
    echo -e "${RED}[ERROR] OpenAI API key not configured!${NC}"
    echo -e "${YELLOW}Please edit .env file and set your OPENAI_API_KEY.${NC}"
    exit 1
fi

# Start Neo4j if Docker is available
echo -e "${YELLOW}[1/3] Checking Neo4j status...${NC}"
if command_exists docker; then
    if docker info >/dev/null 2>&1; then
        # Check if container exists and start if needed
        if ! docker ps --filter "name=neo4j-kg-demo" --format "{{.Names}}" | grep -q "neo4j-kg-demo"; then
            if docker ps -a --filter "name=neo4j-kg-demo" --format "{{.Names}}" | grep -q "neo4j-kg-demo"; then
                echo -e "${GRAY}  Starting Neo4j container...${NC}"
                docker start neo4j-kg-demo >/dev/null
                sleep 10  # Wait for Neo4j to start
            else
                echo -e "${GRAY}  Starting Neo4j via Docker Compose...${NC}"
                if command_exists docker-compose; then
                    docker-compose up -d 2>/dev/null
                else
                    docker compose up -d 2>/dev/null
                fi
                sleep 15  # Wait for Neo4j to start
            fi
        fi
        echo -e "${GREEN}  Neo4j is running${NC}"
    else
        echo -e "${YELLOW}[WARNING] Docker not running. Assuming external Neo4j.${NC}"
    fi
else
    echo -e "${YELLOW}[WARNING] Docker not found. Assuming external Neo4j.${NC}"
fi

# Activate virtual environment
echo ""
echo -e "${YELLOW}[2/3] Activating virtual environment...${NC}"
source "$VENV_PATH/bin/activate"
echo -e "${GREEN}  Virtual environment activated${NC}"

# Run demo
echo ""
echo -e "${YELLOW}[3/3] Starting demo...${NC}"
echo ""
echo -e "${GREEN}============================================================${NC}"
echo ""

python "$SCRIPT_DIR/demo.py"
