#!/usr/bin/env bash
# Creates the aws30-orders table (on-demand) with one global secondary index, TTL and PITR.
set -euo pipefail

aws dynamodb create-table \
  --table-name aws30-orders \
  --billing-mode PAY_PER_REQUEST \
  --attribute-definitions \
    AttributeName=pk,AttributeType=S \
    AttributeName=sk,AttributeType=S \
    AttributeName=status,AttributeType=S \
    AttributeName=created_at,AttributeType=S \
  --key-schema AttributeName=pk,KeyType=HASH AttributeName=sk,KeyType=RANGE \
  --global-secondary-indexes '[{
    "IndexName": "status-created_at",
    "KeySchema": [{"AttributeName": "status", "KeyType": "HASH"},
                  {"AttributeName": "created_at", "KeyType": "RANGE"}],
    "Projection": {"ProjectionType": "INCLUDE", "NonKeyAttributes": ["total"]}
  }]' \
  --sse-specification Enabled=true \
  --deletion-protection-enabled \
  --tags Key=project,Value=aws-30-days >/dev/null

aws dynamodb wait table-exists --table-name aws30-orders
aws dynamodb update-time-to-live --table-name aws30-orders \
  --time-to-live-specification Enabled=true,AttributeName=expires_at >/dev/null
aws dynamodb update-continuous-backups --table-name aws30-orders \
  --point-in-time-recovery-specification PointInTimeRecoveryEnabled=true >/dev/null
echo "Table aws30-orders ready."
