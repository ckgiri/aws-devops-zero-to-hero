#!/usr/bin/env bash
# Deploys the aws30-pipeline stack.
# Usage: CONNECTION_ARN=arn:... REPO=owner/repo [APPROVAL_EMAIL=you@example.com] ./deploy.sh
set -euo pipefail

: "${CONNECTION_ARN:?Set CONNECTION_ARN}"
: "${REPO:?Set REPO to owner/repository}"
cd "$(dirname "$0")/.."

STATUS="$(aws codeconnections get-connection --connection-arn "$CONNECTION_ARN" \
  --query 'Connection.ConnectionStatus' --output text)"
if [ "$STATUS" != "AVAILABLE" ]; then
  echo "Connection status is $STATUS. Finish the handshake in the console first." >&2
  exit 1
fi

aws cloudformation deploy \
  --stack-name aws30-pipeline \
  --template-file templates/pipeline.yaml \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
    "ConnectionArn=${CONNECTION_ARN}" \
    "FullRepositoryId=${REPO}" \
    "ApprovalEmail=${APPROVAL_EMAIL:-}"

aws cloudformation describe-stacks --stack-name aws30-pipeline \
  --query 'Stacks[0].Outputs' --output table
