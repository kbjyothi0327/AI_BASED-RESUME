#!/bin/bash
set -euo pipefail

apt-get update -y
apt-get install -y python3 python3-venv python3-pip nginx curl git

# Install Node.js 20 LTS for building the React Vite frontend
curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
apt-get install -y nodejs

mkdir -p /opt/resume-ranker
INSTANCE_ID=$(curl -s http://169.254.169.254/latest/meta-data/instance-id || echo "ec2-host")

cat <<EOF >/opt/resume-ranker/.env
APP_ENV=production
DEBUG=false
API_HOST=127.0.0.1
API_PORT=8000
CORS_ORIGINS=*
AWS_REGION=${aws_region}
EC2_INSTANCE_ID=$INSTANCE_ID
S3_BUCKET_NAME=${s3_bucket_name}
DATABASE_URL=${database_url}
RDS_SSL_MODE=require
CLOUDWATCH_ENABLED=true
CLOUDWATCH_LOG_GROUP=${log_group}
CLOUDWATCH_LOG_STREAM=$INSTANCE_ID
CLOUDWATCH_METRIC_NAMESPACE=ResumeRanker/Platform
AI_PROVIDER=auto
EOF

echo "EC2 environment bootstrapped at /opt/resume-ranker/.env"
