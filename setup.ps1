<#
.SYNOPSIS
    One-click setup script for Knowledge-Graph-RAG project (Windows)

.DESCRIPTION
    This script automates the entire development environment setup:
    - Creates Python virtual environment
    - Installs Python dependencies
    - Starts Neo4j via Docker
    - Configures environment variables

.NOTES
    Prerequisites: Python 3.10+ and Docker Desktop must be installed
    After running this script, only configure your OPENAI_API_KEY in .env
#>

param(
    [switch]$SkipDocker,
    [switch]$Force
)

$ErrorActionPreference = "Stop"
$ProjectRoot = $PSScriptRoot

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  Knowledge-Graph-RAG - Automated Setup Script (Windows)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

# Function to check if a command exists
function Test-Command {
    param([string]$Command)
    $null = Get-Command $Command -ErrorAction SilentlyContinue
    return $?
}

# Function to wait for Neo4j to be ready
function Wait-ForNeo4j {
    param([int]$MaxAttempts = 30, [int]$DelaySeconds = 5)
    
    Write-Host "Waiting for Neo4j to be ready..." -ForegroundColor Yellow
    
    for ($i = 1; $i -le $MaxAttempts; $i++) {
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:7474" -UseBasicParsing -TimeoutSec 5 -ErrorAction SilentlyContinue
            if ($response.StatusCode -eq 200) {
                Write-Host "[OK] Neo4j is ready!" -ForegroundColor Green
                return $true
            }
        }
        catch {
            Write-Host "  Attempt $i/$MaxAttempts - Neo4j not ready yet..." -ForegroundColor Gray
            Start-Sleep -Seconds $DelaySeconds
        }
    }
    
    Write-Host "[ERROR] Neo4j failed to start within the timeout period" -ForegroundColor Red
    return $false
}

# Step 1: Check Python installation
Write-Host "[1/6] Checking Python installation..." -ForegroundColor Yellow
if (-not (Test-Command "python")) {
    Write-Host "[ERROR] Python is not installed or not in PATH" -ForegroundColor Red
    Write-Host "Please install Python 3.10+ from https://www.python.org/downloads/" -ForegroundColor Yellow
    exit 1
}

$pythonVersion = python --version 2>&1
Write-Host "  Found: $pythonVersion" -ForegroundColor Green

# Step 2: Check Docker installation
Write-Host ""
Write-Host "[2/6] Checking Docker installation..." -ForegroundColor Yellow
if (-not $SkipDocker) {
    if (-not (Test-Command "docker")) {
        Write-Host "[ERROR] Docker is not installed or not in PATH" -ForegroundColor Red
        Write-Host "Please install Docker Desktop from https://www.docker.com/products/docker-desktop/" -ForegroundColor Yellow
        Write-Host "Or run with -SkipDocker flag if using external Neo4j" -ForegroundColor Yellow
        exit 1
    }
    
    # Check if Docker daemon is running
    try {
        docker info 2>&1 | Out-Null
        Write-Host "  Docker is installed and running" -ForegroundColor Green
    }
    catch {
        Write-Host "[ERROR] Docker Desktop is not running" -ForegroundColor Red
        Write-Host "Please start Docker Desktop and try again" -ForegroundColor Yellow
        exit 1
    }
}
else {
    Write-Host "  Skipping Docker check (using external Neo4j)" -ForegroundColor Gray
}

# Step 3: Create virtual environment
Write-Host ""
Write-Host "[3/6] Setting up Python virtual environment..." -ForegroundColor Yellow
$venvPath = Join-Path $ProjectRoot "knowgraphvenv"

if ((Test-Path $venvPath) -and -not $Force) {
    Write-Host "  Virtual environment already exists" -ForegroundColor Gray
    Write-Host "  Use -Force to recreate" -ForegroundColor Gray
}
else {
    if (Test-Path $venvPath) {
        Write-Host "  Removing existing virtual environment..." -ForegroundColor Gray
        Remove-Item -Recurse -Force $venvPath
    }
    
    Write-Host "  Creating virtual environment..." -ForegroundColor Gray
    python -m venv $venvPath
    Write-Host "  Virtual environment created" -ForegroundColor Green
}

# Step 4: Install Python dependencies
Write-Host ""
Write-Host "[4/6] Installing Python dependencies..." -ForegroundColor Yellow
$activateScript = Join-Path $venvPath "Scripts\Activate.ps1"
$pipPath = Join-Path $venvPath "Scripts\pip.exe"

# Activate and install
& $activateScript
& $pipPath install --upgrade pip --quiet
& $pipPath install -r (Join-Path $ProjectRoot "requirements.txt")

if ($LASTEXITCODE -eq 0) {
    Write-Host "  Dependencies installed successfully" -ForegroundColor Green
}
else {
    Write-Host "[ERROR] Failed to install dependencies" -ForegroundColor Red
    exit 1
}

# Step 5: Start Neo4j via Docker
Write-Host ""
Write-Host "[5/6] Starting Neo4j database..." -ForegroundColor Yellow
if (-not $SkipDocker) {
    Push-Location $ProjectRoot
    
    # Check if container already exists
    $existingContainer = docker ps -a --filter "name=neo4j-kg-demo" --format "{{.Names}}" 2>$null
    
    if ($existingContainer) {
        # Check if it's running
        $runningContainer = docker ps --filter "name=neo4j-kg-demo" --format "{{.Names}}" 2>$null
        if ($runningContainer) {
            Write-Host "  Neo4j container is already running" -ForegroundColor Gray
        }
        else {
            Write-Host "  Starting existing Neo4j container..." -ForegroundColor Gray
            docker start neo4j-kg-demo
        }
    }
    else {
        Write-Host "  Starting Neo4j container via Docker Compose..." -ForegroundColor Gray
        docker-compose up -d
    }
    
    Pop-Location
    
    # Wait for Neo4j to be ready
    if (-not (Wait-ForNeo4j)) {
        Write-Host "[WARNING] Neo4j may not be fully ready. Check Docker logs if issues occur." -ForegroundColor Yellow
    }
}
else {
    Write-Host "  Skipping Neo4j startup (using external Neo4j)" -ForegroundColor Gray
}

# Step 6: Setup environment file
Write-Host ""
Write-Host "[6/6] Configuring environment..." -ForegroundColor Yellow
$envFile = Join-Path $ProjectRoot ".env"
$envExampleFile = Join-Path $ProjectRoot ".env.example"

if (-not (Test-Path $envFile)) {
    Copy-Item $envExampleFile $envFile
    Write-Host "  Created .env file from template" -ForegroundColor Green
}
else {
    Write-Host "  .env file already exists" -ForegroundColor Gray
}

# Check if API key is configured
$envContent = Get-Content $envFile -Raw
if ($envContent -match "OPENAI_API_KEY=your_openai_api_key_here") {
    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Yellow
    Write-Host "  ACTION REQUIRED: Configure your OpenAI API Key" -ForegroundColor Yellow
    Write-Host "============================================================" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  1. Open the .env file in the project root" -ForegroundColor White
    Write-Host "  2. Replace 'your_openai_api_key_here' with your actual API key" -ForegroundColor White
    Write-Host "  3. Save the file" -ForegroundColor White
    Write-Host ""
}

# Final summary
Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  Setup Complete!" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
Write-Host ""
Write-Host "  Next steps:" -ForegroundColor White
Write-Host "  1. Configure OPENAI_API_KEY in .env file (if not done)" -ForegroundColor White
Write-Host "  2. Run the demo: .\run.ps1" -ForegroundColor White
Write-Host "     Or manually: .\knowgraphvenv\Scripts\Activate.ps1; python demo.py" -ForegroundColor Gray
Write-Host ""
Write-Host "  Neo4j Browser: http://localhost:7474" -ForegroundColor Cyan
Write-Host "  Username: neo4j" -ForegroundColor Cyan
Write-Host "  Password: knowledge_graph_demo_2024" -ForegroundColor Cyan
Write-Host ""
