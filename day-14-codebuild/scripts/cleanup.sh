#!/usr/bin/env bash
# Deletes the Day 14 project, report group, role and artifact bucket.
set -euo pipefail

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
REGION="${AWS_REGION:-us-east-1}"
BUCKET="aws30-artifacts-${ACCOUNT_ID}"

aws codebuild delete-project --name aws30-build || true
aws codebuild delete-report-group \
  --arn "arn:aws:codebuild:${REGION}:${ACCOUNT_ID}:report-group/aws30-build-unit-tests" --delete-reports || true
aws iam delete-role-policy --role-name aws30-codebuild-role --policy-name build || true
aws iam delete-role --role-name aws30-codebuild-role || true
if [ "${KEEP_BUCKET:-}" != "1" ]; then
  aws s3 rm "s3://${BUCKET}" --recursive || true
  aws s3api delete-bucket --bucket "$BUCKET" || true
fi
aws logs delete-log-group --log-group-name /aws/codebuild/aws30-build || true
echo "Day 14 cleanup done."
