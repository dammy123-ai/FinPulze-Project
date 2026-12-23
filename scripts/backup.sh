#!/bin/bash
set -euo pipefail

source /home/ubuntu/app/.env

BUCKET="finpulze-backups-dammy-2026"
export AWS_DEFAULT_REGION="eu-west-2"
TS=$(date +%Y-%m-%d_%H-%M-%S)
FILE="/tmp/finpulze_${TS}.sql.gz"

docker exec finpulze_db pg_dump -U "$POSTGRES_USER" "$POSTGRES_DB" | gzip > "$FILE"
/snap/bin/aws s3 cp "$FILE" "s3://${BUCKET}/backups/finpulze_${TS}.sql.gz"
rm -f "$FILE"

echo "$(date) backup OK: finpulze_${TS}.sql.gz"
