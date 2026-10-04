#!/usr/bin/env bash
# Stops recording, empties the audit bucket and deletes the stack.
set -euo pipefail

aws configservice stop-configuration-recorder --configuration-recorder-name aws30-recorder 2>/dev/null || true
BUCKET="aws30-audit-$(aws sts get-caller-identity --query Account --output text)-${AWS_REGION:-us-east-1}"
aws cloudtrail stop-logging --name aws30-trail 2>/dev/null || true
aws s3 rm "s3://${BUCKET}" --recursive || true
aws cloudformation delete-stack --stack-name aws30-governance
aws cloudformation wait stack-delete-complete --stack-name aws30-governance
echo "Day 19 cleanup done. Event history (90 days) stays available at no cost."
