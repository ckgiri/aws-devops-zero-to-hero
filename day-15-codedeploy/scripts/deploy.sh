#!/usr/bin/env bash
# Bundles ../bundle, uploads it to S3 and starts a deployment.
set -euo pipefail

cd "$(dirname "$0")/.."
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="aws30-artifacts-${ACCOUNT_ID}"
KEY="aws30-app/bundle-$(date +%Y%m%d%H%M%S).zip"

aws deploy push --application-name aws30-app --source bundle --s3-location "s3://${BUCKET}/${KEY}" >/dev/null
aws deploy create-deployment \
  --application-name aws30-app \
  --deployment-group-name aws30-dg \
  --s3-location "bucket=${BUCKET},key=${KEY},bundleType=zip" \
  --query deploymentId --output text
