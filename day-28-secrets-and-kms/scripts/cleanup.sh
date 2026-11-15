#!/usr/bin/env bash
set -euo pipefail
aws secretsmanager delete-secret --secret-id aws30/app/db --force-delete-without-recovery >/dev/null || true
aws ssm delete-parameters --names /aws30/app/log_level /aws30/app/feature_new_checkout /aws30/app/api_key >/dev/null || true
KEY_ID="$(aws kms describe-key --key-id alias/aws30-app --query KeyMetadata.KeyId --output text 2>/dev/null || true)"
if [ -n "$KEY_ID" ]; then
  aws kms delete-alias --alias-name alias/aws30-app
  aws kms schedule-key-deletion --key-id "$KEY_ID" --pending-window-in-days 7 >/dev/null
  echo "KMS key scheduled for deletion in 7 days (the minimum). Cancel with cancel-key-deletion if needed."
fi
