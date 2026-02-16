# Quick Start Guide

Get the demo running in under 2 minutes with automated setup!

## Prerequisites

- **Python 3.10+** installed
- **Docker Desktop** installed and running
- **OpenAI API key** ([Get one here](https://platform.openai.com/api-keys))

---

## One-Click Setup (Recommended)

### Windows (PowerShell)

```powershell
# 1. Run the automated setup script
.\setup.ps1

# 2. Edit .env file and add your OpenAI API key
# (The script will remind you if not configured)

# 3. Run the demo
.\run.ps1
```

### Linux/Mac (Bash)

```bash
# 1. Make scripts executable
chmod +x setup.sh run.sh

# 2. Run the automated setup script
./setup.sh

# 3. Edit .env file and add your OpenAI API key
# (The script will remind you if not configured)

# 4. Run the demo
./run.sh
```

**That's it!** The setup script automatically:
- Creates a Python virtual environment
- Installs all dependencies
- Starts Neo4j via Docker
- Configures default settings

---

## Manual Setup (Alternative)

If you prefer manual setup or need more control:

### Step 1: Set Up Neo4j (1 minute)

```bash
# Start Neo4j with Docker
docker-compose up -d

# Verify it's running
docker ps
```

You should see `knowledge-graph-neo4j` running on ports 7474 and 7687.

**Neo4j Browser**: http://localhost:7474
- Username: `neo4j`
- Password: `knowledge_graph_demo_2024`

### Step 2: Set Up Python Environment (2 minutes)

```bash
# Create virtual environment
python -m venv knowgraphvenv

# Activate it
# Windows:
knowgraphvenv\Scripts\activate
# macOS/Linux:
source knowgraphvenv/bin/activate

# Install dependencies
pip install -r requirements.txt
```

### Step 3: Configure Environment (30 seconds)

```bash
# Copy the example environment file
cp .env.example .env

# Edit .env and add your OpenAI API key
# OPENAI_API_KEY=sk-your-actual-api-key-here
```

### Step 4: Run the Demo

```bash
python demo.py
```

---

## First Time Setup

When you run the demo for the first time:

1. It will load the sample API documentation
2. Build the vector index (Traditional RAG) - ~5 seconds
3. Build the knowledge graph - ~2-3 minutes (one-time only!)
4. Show the interactive menu

## Recommended First Demo Flow

From the menu, try this sequence:

1. **Option 1**: Run single question comparison
   - Choose question **1** or **3** (most impressive)
   - Compare both answers

2. **Option 3**: Visualize knowledge graph
   - Open the generated `knowledge_graph.html` in your browser
   - Zoom and explore the graph

3. **Option 4**: Interactive mode
   - Ask your own questions
   - See real-time comparisons

---

## Troubleshooting

### Setup script fails

**Windows**: Run PowerShell as Administrator if you get permission errors:
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

**Linux/Mac**: Make sure scripts are executable:
```bash
chmod +x setup.sh run.sh
```

### Neo4j won't start

```bash
# Check if port 7687 is already in use
docker ps -a

# Stop any existing Neo4j containers
docker stop knowledge-graph-neo4j
docker rm knowledge-graph-neo4j

# Try again
docker-compose up -d
```

### Python packages won't install

```bash
# Upgrade pip first
python -m pip install --upgrade pip

# Install with binary wheels only (avoids compilation issues)
pip install numpy --only-binary :all:
pip install -r requirements.txt
```

### "Invalid API key" error

1. Make sure you edited `.env` (not `.env.example`)
2. Copy your full API key including `sk-`
3. No quotes needed around the key

### Demo is slow

First run is slow because it builds the knowledge graph. Subsequent runs use the cached graph and are much faster!

---

## Script Reference

| Script | Description |
|--------|-------------|
| `setup.ps1` / `setup.sh` | Full environment setup (run once) |
| `run.ps1` / `run.sh` | Quick start the demo |
| `docker-compose.yml` | Neo4j container configuration |

### Setup Script Options

**Windows:**
```powershell
.\setup.ps1 -Force        # Recreate virtual environment
.\setup.ps1 -SkipDocker   # Skip Docker/Neo4j (use external Neo4j)
```

**Linux/Mac:**
```bash
./setup.sh --force        # Recreate virtual environment
./setup.sh --skip-docker  # Skip Docker/Neo4j (use external Neo4j)
```

---

## Stopping the Demo

```bash
# Stop Python demo: Ctrl+C

# Stop Neo4j (optional)
docker-compose down

# Stop Neo4j and delete data (clean slate)
docker-compose down -v
```

---

## What's Next?

- Read the full [README.md](README.md) for detailed documentation
- Try all 7 demo questions
- Customize with your own data
- Present to your audience!

---

**You're ready to demo!** 
