.PHONY: up down restart logs clean build init spark-submit

## Start all services
up:
	docker compose up -d

## Stop all services
down:
	docker compose down

## Restart all services
restart:
	docker compose restart

## Tail logs for all services (or SERVICE=name for one)
logs:
	docker compose logs -f $(SERVICE)

## Build all custom images
build:
	docker compose build

## Initialize floci AWS resources (S3 buckets, IAM roles, log groups)
init:
	docker compose run --rm init-aws

## Destroy everything including volumes
clean:
	docker compose down -v --remove-orphans

## Submit a PySpark job to the local Spark cluster
## Usage: make spark-submit JOB=/opt/spark/jobs/example_job.py
spark-submit:
	docker compose exec spark-master spark-submit \
		--master spark://spark-master:7077 \
		$(JOB)

## Open a PySpark shell on the master
spark-shell:
	docker compose exec spark-master pyspark \
		--master spark://spark-master:7077

## Generate new Airflow Fernet key
fernet-key:
	python3 -c "from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())"

## Print current floci service status
floci-status:
	docker compose exec init-aws aws --endpoint-url http://floci:${FLOCI_PORT:-4566} \
		--region ${AWS_DEFAULT_REGION:-us-east-1} s3 ls
