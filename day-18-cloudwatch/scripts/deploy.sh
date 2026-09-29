#!/usr/bin/env bash
# Usage: INSTANCE_ID=i-0123 ALERT_EMAIL=you@example.com ./deploy.sh
set -euo pipefail

: "${INSTANCE_ID:?Set INSTANCE_ID}"
: "${ALERT_EMAIL:?Set ALERT_EMAIL}"
cd "$(dirname "$0")/.."

aws cloudformation deploy \
  --stack-name aws30-monitoring \
  --template-file templates/monitoring.yaml \
  --parameter-overrides "InstanceId=${INSTANCE_ID}" "AlertEmail=${ALERT_EMAIL}"

aws cloudformation describe-stacks --stack-name aws30-monitoring \
  --query 'Stacks[0].Outputs' --output table
echo "Confirm the SNS subscription email before testing alarms."
