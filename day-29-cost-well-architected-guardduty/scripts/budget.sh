#!/usr/bin/env bash
# Creates a $10 monthly budget with alerts at 50% actual, 80% actual and 100% forecast.
# Usage: ALERT_EMAIL=you@example.com ./budget.sh
set -euo pipefail
: "${ALERT_EMAIL:?Set ALERT_EMAIL}"
cd "$(dirname "$0")/.."
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"

notification() {  # type threshold
  printf '{"Notification":{"NotificationType":"%s","ComparisonOperator":"GREATER_THAN","Threshold":%s,"ThresholdType":"PERCENTAGE"},"Subscribers":[{"SubscriptionType":"EMAIL","Address":"%s"}]}' \
    "$1" "$2" "$ALERT_EMAIL"
}

aws budgets create-budget --account-id "$ACCOUNT_ID" \
  --budget file://budgets/budget.json \
  --notifications-with-subscribers \
    "[$(notification ACTUAL 50),$(notification ACTUAL 80),$(notification FORECASTED 100)]"
echo "Budget aws30-monthly created for account ${ACCOUNT_ID}."
