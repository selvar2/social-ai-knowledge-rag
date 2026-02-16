#!/bin/bash
#
# One-click setup script for Knowledge-Graph-RAG project (Linux/Mac)
#
# This script automates the entire development environment setup:
# - Creates Python virtual environment
# - Installs Python dependencies  
# - Starts Neo4j via Docker
# - Configures environment variables
#
# Prerequisites: Python 3.10+ and Docker must be installed
# After running this script, only configure your OPENAI_API_KEY in .env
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

# Parse arguments
SKIP_DOCKER=false
FORCE=false
while [[ "$#" -gt 0 ]]; do
    case $1 in
        --skip-docker) SKIP_DOCKER=true ;;
        --force) FORCE=true ;;
        *) echo "Unknown parameter: $1"; exit 1 ;;
    esac
    shift
done

echo ""
echo -e "${CYAN}============================================================${NC}"
echo -e "${CYAN}  Knowledge-Graph-RAG - Automated Setup Script (Linux/Mac)${NC}"
echo -e "${CYAN}============================================================${NC}"
echo ""

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to wait for Neo4j to be ready
wait_for_neo4j() {
    local max_attempts=30
    local delay=5
    
    echo -e "${YELLOW}Waiting for Neo4j to be ready...${NC}"
    
    for ((i=1; i<=max_attempts; i++)); do
        if curl -s -o /dev/null -w "%{http_code}" http://localhost:7474 | grep -q "200"; then
            echo -e "${GREEN}[OK] Neo4j is ready!${NC}"
            return 0
        fi
        echo -e "${GRAY}  Attempt $i/$max_attempts - Neo4j not ready yet...${NC}"
        sleep $delay
    done
    
    echo -e "${RED}[ERROR] Neo4j failed to start within the timeout period${NC}"
    return 1
}

# Step 1: Check Python installation
echo -e "${YELLOW}[1/6] Checking Python installation...${NC}"
if ! command_exists python3; then
    echo -e "${RED}[ERROR] Python3 is not installed${NC}"
    echo -e "${YELLOW}Please install Python 3.10+ using your package manager${NC}"
    echo "  Ubuntu/Debian: sudo apt install python3 python3-venv python3-pip"
    echo "  macOS: brew install python3"
    exit 1
fi

PYTHON_VERSION=$(python3 --version)
echo -e "${GREEN}  Found: $PYTHON_VERSION${NC}"

# Step 2: Check Docker installation
echo ""
echo -e "${YELLOW}[2/6] Checking Docker installation...${NC}"
if [ "$SKIP_DOCKER" = false ]; then
    if ! command_exists docker; then
        echo -e "${RED}[ERROR] Docker is not installed${NC}"
        echo -e "${YELLOW}Please install Docker:${NC}"
        echo "  Ubuntu: sudo apt install docker.io docker-compose"
        echo "  macOS: Install Docker Desktop from https://www.docker.com/products/docker-desktop/"
        echo "  Or run with --skip-docker flag if using external Neo4j"
        exit 1
    fi
    
    # Check if Docker daemon is running
    if ! docker info >/dev/null 2>&1; then
        echo -e "${RED}[ERROR] Docker daemon is not running${NC}"
        echo -e "${YELLOW}Please start Docker and try again${NC}"
        exit 1
    fi
    
    echo -e "${GREEN}  Docker is installed and running${NC}"
else
    echo -e "${GRAY}  Skipping Docker check (using external Neo4j)${NC}"
fi

# Step 3: Create virtual environment
echo ""
echo -e "${YELLOW}[3/6] Setting up Python virtual environment...${NC}"
VENV_PATH="$SCRIPT_DIR/knowgraphvenv"

if [ -d "$VENV_PATH" ] && [ "$FORCE" = false ]; then
    echo -e "${GRAY}  Virtual environment already exists${NC}"
    echo -e "${GRAY}  Use --force to recreate${NC}"
else
    if [ -d "$VENV_PATH" ]; then
        echo -e "${GRAY}  Removing existing virtual environment...${NC}"
        rm -rf "$VENV_PATH"
    fi
    
    echo -e "${GRAY}  Creating virtual environment...${NC}"
    python3 -m venv "$VENV_PATH"
    echo -e "${GREEN}  Virtual environment created${NC}"
fi

# Step 4: Install Python dependencies
echo ""
echo -e "${YELLOW}[4/6] Installing Python dependencies...${NC}"
source "$VENV_PATH/bin/activate"
pip install --upgrade pip --quiet
pip install -r "$SCRIPT_DIR/requirements.txt"

if [ $? -eq 0 ]; then
    echo -e "${GREEN}  Dependencies installed successfully${NC}"
else
    echo -e "${RED}[ERROR] Failed to install dependencies${NC}"
    exit 1
fi

# Step 5: Start Neo4j via Docker
echo ""
echo -e "${YELLOW}[5/6] Starting Neo4j database...${NC}"
if [ "$SKIP_DOCKER" = false ]; then
    # Check if docker-compose or docker compose is available
    if command_exists docker-compose; then
        DOCKER_COMPOSE="docker-compose"
    else
        DOCKER_COMPOSE="docker compose"
    fi
    
    # Check if container already exists and is running
    if docker ps --filter "name=neo4j-kg-demo" --format "{{.Names}}" | grep -q "neo4j-kg-demo"; then
        echo -e "${GRAY}  Neo4j container is already running${NC}"
    elif docker ps -a --filter "name=neo4j-kg-demo" --format "{{.Names}}" | grep -q "neo4j-kg-demo"; then
        echo -e "${GRAY}  Starting existing Neo4j container...${NC}"
        docker start neo4j-kg-demo
    else
        echo -e "${GRAY}  Starting Neo4j container via Docker Compose...${NC}"
        $DOCKER_COMPOSE up -d
    fi
    
    # Wait for Neo4j to be ready
    if ! wait_for_neo4j; then
        echo -e "${YELLOW}[WARNING] Neo4j may not be fully ready. Check Docker logs if issues occur.${NC}"
    fi
else
    echo -e "${GRAY}  Skipping Neo4j startup (using external Neo4j)${NC}"
fi

# Step 6: Setup environment file
echo ""
echo -e "${YELLOW}[6/6] Configuring environment...${NC}"
ENV_FILE="$SCRIPT_DIR/.env"
ENV_EXAMPLE="$SCRIPT_DIR/.env.example"

if [ ! -f "$ENV_FILE" ]; then
    cp "$ENV_EXAMPLE" "$ENV_FILE"
    echo -e "${GREEN}  Created .env file from template${NC}"
else
    echo -e "${GRAY}  .env file already exists${NC}"
fi

# Check if API key is configured
if grep -q "OPENAI_API_KEY=your_openai_api_key_here" "$ENV_FILE"; then
    echo ""
    echo -e "${YELLOW}============================================================${NC}"
    echo -e "${YELLOW}  ACTION REQUIRED: Configure your OpenAI API Key${NC}"
    echo -e "${YELLOW}============================================================${NC}"
    echo ""
    echo -e "  1. Open the .env file in the project root"
    echo -e "  2. Replace 'your_openai_api_key_here' with your actual API key"
    echo -e "  3. Save the file"
    echo ""
fi

# Final summary
echo ""
echo -e "${GREEN}============================================================${NC}"
echo -e "${GREEN}  Setup Complete!${NC}"
echo -e "${GREEN}============================================================${NC}"
echo ""
echo -e "  Next steps:"
echo -e "  1. Configure OPENAI_API_KEY in .env file (if not done)"
echo -e "  2. Run the demo: ./run.sh"
echo -e "${GRAY}     Or manually: source knowgraphvenv/bin/activate && python demo.py${NC}"
echo ""
echo -e "${CYAN}  Neo4j Browser: http://localhost:7474${NC}"
echo -e "${CYAN}  Username: neo4j${NC}"
echo -e "${CYAN}  Password: knowledge_graph_demo_2024${NC}"
echo ""
