#!/usr/bin/env bash
# Removes the budget and GuardDuty detector. Keep both if this is your real account.
set -euo pipefail
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
aws budgets delete-budget --account-id "$ACCOUNT_ID" --budget-name aws30-monthly || true
DETECTOR="$(aws guardduty list-detectors --query 'DetectorIds[0]' --output text)"
if [ "$DETECTOR" != "None" ]; then
  aws guardduty delete-detector --detector-id "$DETECTOR"
  echo "GuardDuty detector deleted."
fi
