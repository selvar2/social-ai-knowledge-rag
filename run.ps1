<#
.SYNOPSIS
    Quick-run script for Knowledge-Graph-RAG demo (Windows)

.DESCRIPTION
    Starts Neo4j (if not running), activates the virtual environment,
    and runs the demo.py script.

.NOTES
    Run setup.ps1 first if you haven't set up the environment yet.
#>

$ErrorActionPreference = "Stop"
$ProjectRoot = $PSScriptRoot

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  Knowledge-Graph-RAG - Quick Run (Windows)" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

# Function to check if a command exists
function Test-Command {
    param([string]$Command)
    $null = Get-Command $Command -ErrorAction SilentlyContinue
    return $?
}

# Check if virtual environment exists
$venvPath = Join-Path $ProjectRoot "knowgraphvenv"
if (-not (Test-Path $venvPath)) {
    Write-Host "[ERROR] Virtual environment not found!" -ForegroundColor Red
    Write-Host "Please run setup.ps1 first to set up the environment." -ForegroundColor Yellow
    exit 1
}

# Check if .env file exists
$envFile = Join-Path $ProjectRoot ".env"
if (-not (Test-Path $envFile)) {
    Write-Host "[ERROR] .env file not found!" -ForegroundColor Red
    Write-Host "Please run setup.ps1 first to set up the environment." -ForegroundColor Yellow
    exit 1
}

# Check if API key is configured
$envContent = Get-Content $envFile -Raw
if ($envContent -match "OPENAI_API_KEY=your_openai_api_key_here") {
    Write-Host "[ERROR] OpenAI API key not configured!" -ForegroundColor Red
    Write-Host "Please edit .env file and set your OPENAI_API_KEY." -ForegroundColor Yellow
    exit 1
}

# Start Neo4j if Docker is available
Write-Host "[1/3] Checking Neo4j status..." -ForegroundColor Yellow
if (Test-Command "docker") {
    try {
        docker info 2>&1 | Out-Null
        
        # Check if any Neo4j container is running on port 7687
        $neo4jRunning = docker ps --filter "publish=7687" --format "{{.Names}}" 2>$null
        if ($neo4jRunning) {
            Write-Host "  Neo4j is running ($neo4jRunning)" -ForegroundColor Green
        }
        else {
            # Check for our container
            $existingContainer = docker ps -a --filter "name=neo4j-kg-demo" --format "{{.Names}}" 2>$null
            if ($existingContainer) {
                Write-Host "  Starting Neo4j container..." -ForegroundColor Gray
                docker start neo4j-kg-demo | Out-Null
                Start-Sleep -Seconds 10  # Wait for Neo4j to start
            }
            else {
                Write-Host "  Starting Neo4j via Docker Compose..." -ForegroundColor Gray
                Push-Location $ProjectRoot
                docker-compose up -d 2>$null
                Pop-Location
                Start-Sleep -Seconds 15  # Wait for Neo4j to start
            }
            Write-Host "  Neo4j is running" -ForegroundColor Green
        }
    }
    catch {
        Write-Host "[WARNING] Docker not running. Assuming external Neo4j." -ForegroundColor Yellow
    }
}
else {
    Write-Host "[WARNING] Docker not found. Assuming external Neo4j." -ForegroundColor Yellow
}

# Activate virtual environment
Write-Host ""
Write-Host "[2/3] Activating virtual environment..." -ForegroundColor Yellow
$activateScript = Join-Path $venvPath "Scripts\Activate.ps1"
& $activateScript
Write-Host "  Virtual environment activated" -ForegroundColor Green

# Run demo
Write-Host ""
Write-Host "[3/3] Starting demo..." -ForegroundColor Yellow
Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host ""

$demoScript = Join-Path $ProjectRoot "demo.py"
python $demoScript
