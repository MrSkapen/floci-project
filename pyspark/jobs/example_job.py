"""
Example PySpark job targeting floci S3 (EMR simulation).
Submit via:
  make spark-submit JOB=/opt/spark/jobs/example_job.py
"""
import sys
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, count, current_timestamp


def main(input_path: str, output_path: str) -> None:
    spark = (
        SparkSession.builder
        .appName("FlociExampleJob")
        .getOrCreate()
    )
    spark.sparkContext.setLogLevel("WARN")

    df = spark.createDataFrame(
        [
            ("electronics", "laptop", 999.99),
            ("electronics", "phone", 599.99),
            ("clothing", "jacket", 149.99),
            ("clothing", "jeans", 79.99),
            ("electronics", "tablet", 449.99),
        ],
        schema=["category", "product", "price"],
    )

    result = (
        df.groupBy("category")
        .agg(
            count("*").alias("product_count"),
        )
        .withColumn("processed_at", current_timestamp())
    )

    result.show()
    result.write.mode("overwrite").parquet(output_path)

    spark.stop()


if __name__ == "__main__":
    _input = sys.argv[1] if len(sys.argv) > 1 else "s3a://floci-data/input/"
    _output = sys.argv[2] if len(sys.argv) > 2 else "s3a://floci-data/output/example"
    main(_input, _output)
