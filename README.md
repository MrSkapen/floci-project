# floci dev stack

Local simulation of AWS EMR + MWAA for developing and testing PySpark jobs and Airflow DAGs — no AWS account needed.

## What's inside

| Service | Purpose | Port |
|---|---|---|
| **floci** | AWS emulator (S3, IAM, CloudWatch, Glue, …) | 4566 |
| **Airflow 2.9.2** | MWAA simulation (CeleryExecutor) | 8080 |
| **Spark History Server** | Browse completed Spark job history | 18080 |
| **PostgreSQL 15** | Airflow metadata database | — |
| **Redis 7** | Celery broker | — |

PySpark jobs run in `local[*]` mode inside the Airflow worker container and write to/read from floci S3 via the S3A connector. No separate Spark cluster is needed.

---

## Prerequisites

**Only Docker is required.** Choose one:

- **[Rancher Desktop](https://rancherdesktop.io/)** (open source) — enable `dockerd (moby)` in Preferences → Container Engine
- **[Docker Desktop](https://www.docker.com/products/docker-desktop/)** — free for personal use

Make sure the Docker daemon is running before proceeding.

---

## Quick start

### Windows

Open PowerShell in the repo root and run:

```powershell
.\setup.ps1
```

That's it. The script will:
1. Check that Docker is running (and offer to install Rancher Desktop via `winget` if not)
2. Create `.env` from `.env.example`
3. Build all images
4. Start all services
5. Create S3 buckets, IAM roles, and CloudWatch log groups in floci

> If you get a "running scripts is disabled" error, run PowerShell as Administrator and execute:
> ```powershell
> Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
> ```
> Then retry `.\setup.ps1`.

### macOS / Linux

```bash
cp .env.example .env   # only needed on first clone
make build
make up
make init
```

---

## Service URLs

| URL | Service | Credentials |
|---|---|---|
| http://localhost:8080 | Airflow UI | admin / admin |
| http://localhost:18080 | Spark History Server | — |
| http://localhost:4566 | floci (AWS API endpoint) | — |

---

## Daily commands

### Windows (PowerShell)

```powershell
.\run.ps1 up              # start all services
.\run.ps1 down            # stop all services
.\run.ps1 restart         # restart all services
.\run.ps1 build           # rebuild images after Dockerfile changes
.\run.ps1 init            # re-run AWS resource initialisation
.\run.ps1 clean           # stop and delete all volumes (full reset)
.\run.ps1 logs                             # tail all logs
.\run.ps1 logs -Service airflow-webserver  # tail one service
.\run.ps1 floci-status    # list S3 buckets in floci
.\run.ps1 fernet-key      # generate a new Airflow Fernet key
```

### macOS / Linux (Make)

```bash
make up
make down
make restart
make build
make init
make clean
make logs                    # all services
make logs SERVICE=airflow-webserver
make floci-status
make fernet-key
```

---

## Running PySpark jobs

PySpark jobs live in `pyspark/jobs/`. They are mounted read-only into the Airflow worker at `/opt/spark/jobs/`.

### Trigger via Airflow

1. Open http://localhost:8080
2. Enable and trigger the `example_emr_simulation` DAG
3. It creates an S3 bucket in floci, then runs `example_job.py` in local mode

### Run directly from the Airflow worker

```bash
# macOS / Linux
docker compose exec airflow-worker python /opt/spark/jobs/example_job.py \
  s3a://floci-data/input/ s3a://floci-data/output/example

# Windows
docker compose exec airflow-worker python /opt/spark/jobs/example_job.py `
  s3a://floci-data/input/ s3a://floci-data/output/example
```

---

## Project layout

```
.
├── airflow/
│   ├── dags/               # put your DAGs here
│   ├── plugins/            # custom Airflow plugins
│   ├── logs/               # runtime logs (gitignored)
│   ├── Dockerfile
│   └── requirements.txt    # extra pip packages for Airflow
├── pyspark/
│   ├── jobs/               # put your PySpark scripts here
│   ├── conf/
│   │   └── spark-defaults.conf   # S3A endpoint, memory, event logging
│   └── Dockerfile
├── scripts/
│   └── init-aws.sh         # creates S3 buckets, IAM roles, log groups
├── docker-compose.yml
├── Makefile                # macOS / Linux shortcuts
├── run.ps1                 # Windows shortcuts
├── setup.ps1               # Windows first-time setup
└── .env                    # local config (gitignored — created from .env.example)
```

---

## Configuration

All settings live in `.env` (gitignored). Edit that file to override defaults — never commit it.

| Variable | Default | Description |
|---|---|---|
| `FLOCI_PORT` | `4566` | Host port for the floci AWS endpoint |
| `AWS_DEFAULT_REGION` | `us-east-1` | Fake region used for all AWS calls |
| `S3_BUCKET_DATA` | `floci-data` | Main data bucket |
| `S3_BUCKET_LOGS` | `floci-logs` | Airflow remote log bucket |
| `S3_BUCKET_SCRIPTS` | `floci-scripts` | PySpark script bucket |
| `AIRFLOW_FERNET_KEY` | *(pre-set)* | Encrypt Airflow connections — regenerate for shared deployments |
| `AIRFLOW_SECRET_KEY` | *(pre-set)* | Airflow web server secret |
| `AIRFLOW_UID` | `50000` | Worker UID — leave as `50000` on Windows; set to `$(id -u)` on Linux |

To generate a fresh Fernet key:

```bash
make fernet-key          # macOS / Linux
.\run.ps1 fernet-key     # Windows
```

Paste the output into `.env` as `AIRFLOW_FERNET_KEY`, then restart with `make restart` / `.\run.ps1 restart`.

---

## Full reset

Wipes all containers and volumes (database, S3 data, logs):

```bash
make clean && make build && make up && make init     # macOS / Linux
.\run.ps1 clean; .\run.ps1 build; .\run.ps1 up; .\run.ps1 init  # Windows
```

---

## AWS credentials

floci accepts any non-empty key pair. The defaults in `.env` are:

```
AWS_ACCESS_KEY_ID=test
AWS_SECRET_ACCESS_KEY=test
```

Use the same values in any SDK or CLI call pointing at `http://localhost:4566`.
