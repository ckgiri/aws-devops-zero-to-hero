#!/usr/bin/env bash
# Run ON the client instance. Reads the password from Secrets Manager and opens psql over TLS.
# Usage: DB_HOST=aws30-db.xxxx.us-east-1.rds.amazonaws.com SECRET_ARN=arn:... ./connect.sh [psql args]
set -euo pipefail

: "${DB_HOST:?Set DB_HOST}"
: "${SECRET_ARN:?Set SECRET_ARN}"
REGION="${AWS_REGION:-us-east-1}"

SECRET="$(aws secretsmanager get-secret-value --region "$REGION" --secret-id "$SECRET_ARN" \
  --query SecretString --output text)"
export PGUSER PGPASSWORD
PGUSER="$(echo "$SECRET" | jq -r .username)"
PGPASSWORD="$(echo "$SECRET" | jq -r .password)"

exec psql "host=${DB_HOST} dbname=appdb sslmode=require" "$@"
