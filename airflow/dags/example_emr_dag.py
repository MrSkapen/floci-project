"""
Example DAG simulating an MWAA → EMR PySpark workflow using floci.

Flow:
  ensure S3 bucket exists → run PySpark job directly in the worker (local[*] mode)
"""
from datetime import datetime

from airflow import DAG
from airflow.operators.bash import BashOperator
from airflow.providers.amazon.aws.operators.s3 import S3CreateBucketOperator

with DAG(
    dag_id="example_emr_simulation",
    start_date=datetime(2024, 1, 1),
    schedule=None,
    catchup=False,
    tags=["floci", "emr", "pyspark"],
) as dag:

    create_data_bucket = S3CreateBucketOperator(
        task_id="create_data_bucket",
        bucket_name="floci-data",
        aws_conn_id="aws_default",
    )

    run_pyspark_job = BashOperator(
        task_id="run_pyspark_job",
        bash_command=(
            "python /opt/spark/jobs/example_job.py "
            "s3a://floci-data/input/ "
            "s3a://floci-data/output/example"
        ),
    )

    create_data_bucket >> run_pyspark_job
