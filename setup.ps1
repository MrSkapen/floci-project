#Requires -Version 5.1
<#
.SYNOPSIS
    First-time setup for the floci dev stack on Windows.
    Run once after cloning: .\setup.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

function Write-Step { param($msg) Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-OK   { param($msg) Write-Host "    OK  $msg" -ForegroundColor Green }
function Write-Warn { param($msg) Write-Host "    WARN $msg" -ForegroundColor Yellow }
function Write-Fail { param($msg) Write-Host "    ERR  $msg" -ForegroundColor Red }

# ── Require script to run from the repo root ──────────────────────────────────
if (-not (Test-Path "docker-compose.yml")) {
    Write-Fail "Run this script from the repository root (the folder containing docker-compose.yml)."
    exit 1
}

# ── 1. Check for a container runtime ─────────────────────────────────────────
Write-Step "Checking for Docker..."
if (Get-Command docker -ErrorAction SilentlyContinue) {
    Write-OK (docker --version)
} else {
    Write-Warn "docker not found."
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-Host "    Installing Rancher Desktop (open-source Docker Desktop alternative)..." -ForegroundColor Yellow
        winget install -e --id suse.RancherDesktop
        Write-Host ""
        Write-Warn "Rancher Desktop installed."
        Write-Warn "1. Launch Rancher Desktop from the Start menu."
        Write-Warn "2. In Preferences > Container Engine, select 'dockerd (moby)'."
        Write-Warn "3. Re-run this script once it finishes initializing."
        exit 0
    } else {
        Write-Fail "winget not available. Install a container runtime manually:"
        Write-Host "    Rancher Desktop (open source): https://rancherdesktop.io/" -ForegroundColor White
        Write-Host "    Docker Desktop                : https://www.docker.com/products/docker-desktop/" -ForegroundColor White
        exit 1
    }
}

# ── 2. Verify the Docker daemon is actually running ───────────────────────────
Write-Step "Checking Docker daemon..."
$dockerInfo = docker info 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Fail "Docker daemon is not running. Start Rancher Desktop (or Docker Desktop) and try again."
    exit 1
}
Write-OK "Docker daemon is running."

# ── 3. Create .env from .env.example if missing ───────────────────────────────
Write-Step "Checking .env..."
if (Test-Path ".env") {
    Write-OK ".env already exists."
} elseif (Test-Path ".env.example") {
    Copy-Item ".env.example" ".env"
    Write-OK "Created .env from .env.example (dev defaults — fine for local use)."
} else {
    Write-Fail ".env.example not found. Cannot create .env."
    exit 1
}

# ── 4. Build images ───────────────────────────────────────────────────────────
Write-Step "Building Docker images (this may take a few minutes on first run)..."
docker compose build
if ($LASTEXITCODE -ne 0) { Write-Fail "docker compose build failed."; exit 1 }
Write-OK "Images built."

# ── 5. Start all services ─────────────────────────────────────────────────────
Write-Step "Starting services..."
docker compose up -d
if ($LASTEXITCODE -ne 0) { Write-Fail "docker compose up failed."; exit 1 }
Write-OK "Services started."

# ── 6. Initialize floci AWS resources ────────────────────────────────────────
Write-Step "Initializing floci (S3 buckets, IAM roles, CloudWatch log groups)..."
docker compose run --rm init-aws
if ($LASTEXITCODE -ne 0) { Write-Fail "init-aws failed."; exit 1 }
Write-OK "AWS resources ready."

# ── Done ──────────────────────────────────────────────────────────────────────
Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  Setup complete!" -ForegroundColor Green
Write-Host ""
Write-Host "  Airflow UI    http://localhost:8080  (admin / admin)" -ForegroundColor White
Write-Host "  Spark UI      http://localhost:18080" -ForegroundColor White
Write-Host "  floci (AWS)   http://localhost:4566" -ForegroundColor White
Write-Host ""
Write-Host "  Manage the stack with: .\run.ps1 <command>" -ForegroundColor White
Write-Host "  Run .\run.ps1 to see all available commands." -ForegroundColor White
Write-Host "============================================================" -ForegroundColor Green
