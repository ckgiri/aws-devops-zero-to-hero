#!/usr/bin/env bash
# Deploys CloudTrail and AWS Config, then starts the recorder.
set -euo pipefail
cd "$(dirname "$0")/.."

aws iam create-service-linked-role --aws-service-name config.amazonaws.com 2>/dev/null || true

EXISTING="$(aws configservice describe-configuration-recorders --query 'ConfigurationRecorders[].name' --output text)"
if [ -n "$EXISTING" ] && [ "$EXISTING" != "aws30-recorder" ]; then
  echo "This Region already has a Config recorder ($EXISTING). Only one is allowed. Use it, or try another Region." >&2
  exit 1
fi

aws cloudformation deploy --stack-name aws30-governance --template-file templates/governance.yaml
aws configservice start-configuration-recorder --configuration-recorder-name aws30-recorder
echo "Recorder started. Rules evaluate within about 10 minutes."
