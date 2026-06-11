#Requires -Version 5.1
<#
.SYNOPSIS
    Windows equivalent of the Makefile. Manages the floci dev stack.
.EXAMPLE
    .\run.ps1 up
    .\run.ps1 logs -Service airflow-webserver
    .\run.ps1 spark-submit -Job /opt/spark/jobs/example_job.py
#>
param(
    [Parameter(Position = 0)]
    [string]$Command = "help",

    [string]$Service = "",   # used by: logs
    [string]$Job = ""        # used by: spark-submit
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

switch ($Command) {

    "up" {
        docker compose up -d
    }

    "down" {
        docker compose down
    }

    "restart" {
        docker compose restart
    }

    "build" {
        docker compose build
    }

    "init" {
        docker compose run --rm init-aws
    }

    "clean" {
        docker compose down -v --remove-orphans
    }

    "logs" {
        if ($Service) { docker compose logs -f $Service }
        else          { docker compose logs -f }
    }

    "spark-submit" {
        if (-not $Job) {
            Write-Host "Usage: .\run.ps1 spark-submit -Job /opt/spark/jobs/example_job.py"
            exit 1
        }
        docker compose exec spark-master spark-submit --master spark://spark-master:7077 $Job
    }

    "spark-shell" {
        docker compose exec spark-master pyspark --master spark://spark-master:7077
    }

    "fernet-key" {
        # Uses the Airflow image so no host Python or extra packages are required
        docker run --rm apache/airflow:2.9.2-python3.11 python -c `
            "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"
    }

    "floci-status" {
        $region = if ($env:AWS_DEFAULT_REGION) { $env:AWS_DEFAULT_REGION } else { "us-east-1" }
        $port   = if ($env:FLOCI_PORT)         { $env:FLOCI_PORT }         else { "4566" }
        # Run a one-off aws-cli container on the floci network so it can reach the floci service
        docker compose run --rm --entrypoint "" init-aws `
            aws --endpoint-url "http://floci:$port" --region $region s3 ls
    }

    default {
        Write-Host @"
Usage: .\run.ps1 <command> [options]

Commands:
  up              Start all services
  down            Stop all services
  restart         Restart all services
  build           Build all custom images
  init            Initialize floci AWS resources (S3 buckets, IAM roles, log groups)
  clean           Destroy everything including named volumes
  logs            Tail all logs  (-Service <name> for a single service)
  spark-submit    Submit a PySpark job  (-Job <container-path>)
  spark-shell     Open an interactive PySpark shell on the Spark master
  fernet-key      Generate a new Airflow Fernet key (no host Python needed)
  floci-status    List S3 buckets in the running floci instance
"@
    }
}
