#!/bin/sh
set -e

ENDPOINT="http://floci:${FLOCI_PORT:-4566}"
REGION="${AWS_DEFAULT_REGION:-us-east-1}"
AWS="aws --endpoint-url $ENDPOINT --region $REGION"

# ── Wait for floci ───────────────────────────────────────────────────
echo "[init-aws] Waiting for floci at $ENDPOINT ..."
until $AWS s3 ls > /dev/null 2>&1; do
    echo "[init-aws] Not ready yet, retrying in 3s..."
    sleep 3
done
echo "[init-aws] floci is ready."

# ── S3 buckets ───────────────────────────────────────────────────────
for bucket in \
    "${S3_BUCKET_DATA:-floci-data}" \
    "${S3_BUCKET_LOGS:-floci-logs}" \
    "${S3_BUCKET_SCRIPTS:-floci-scripts}"
do
    if $AWS s3 ls "s3://$bucket" > /dev/null 2>&1; then
        echo "[init-aws] Bucket already exists: $bucket"
    else
        $AWS s3 mb "s3://$bucket"
        echo "[init-aws] Created bucket: $bucket"
    fi
done

# ── CloudWatch log groups ────────────────────────────────────────────
for group in /floci/spark /floci/airflow /floci/emr; do
    $AWS logs create-log-group --log-group-name "$group" 2>/dev/null && \
        echo "[init-aws] Created log group: $group" || \
        echo "[init-aws] Log group already exists: $group"
done

# ── IAM roles (EMR + MWAA simulation) ───────────────────────────────
$AWS iam create-role \
    --role-name EMR_EC2_DefaultRole \
    --assume-role-policy-document '{
        "Version": "2012-10-17",
        "Statement": [{
            "Effect": "Allow",
            "Principal": {"Service": "ec2.amazonaws.com"},
            "Action": "sts:AssumeRole"
        }]
    }' 2>/dev/null && \
    echo "[init-aws] Created role: EMR_EC2_DefaultRole" || \
    echo "[init-aws] Role already exists: EMR_EC2_DefaultRole"

$AWS iam create-role \
    --role-name AmazonMWAAExecutionRole \
    --assume-role-policy-document '{
        "Version": "2012-10-17",
        "Statement": [{
            "Effect": "Allow",
            "Principal": {"Service": "airflow-env.amazonaws.com"},
            "Action": "sts:AssumeRole"
        }]
    }' 2>/dev/null && \
    echo "[init-aws] Created role: AmazonMWAAExecutionRole" || \
    echo "[init-aws] Role already exists: AmazonMWAAExecutionRole"

# ── Inline policy: full S3 access for EMR role ───────────────────────
$AWS iam put-role-policy \
    --role-name EMR_EC2_DefaultRole \
    --policy-name S3FullAccess \
    --policy-document '{
        "Version": "2012-10-17",
        "Statement": [{
            "Effect": "Allow",
            "Action": "s3:*",
            "Resource": "*"
        }]
    }' 2>/dev/null || true

echo "[init-aws] Done. AWS resources initialized."
