#!/usr/bin/env bash
# Prints this month's cost by service and by the Project tag, plus the month-end forecast.
# Cost Explorer API calls cost $0.01 each; this script makes 3.
set -euo pipefail

START="$(date -u +%Y-%m-01)"
END="$(date -u -d tomorrow +%F)"
NEXT_MONTH="$(date -u -d "$START +1 month" +%F)"

echo "== Cost by service, ${START} to today"
aws ce get-cost-and-usage --time-period "Start=${START},End=${END}" \
  --granularity MONTHLY --metrics UnblendedCost \
  --group-by Type=DIMENSION,Key=SERVICE \
  --query 'ResultsByTime[0].Groups[?Metrics.UnblendedCost.Amount>`0.01`].[Keys[0],Metrics.UnblendedCost.Amount]' \
  --output table

echo "== Cost by Project tag (activate the tag in Billing, Cost allocation tags first)"
aws ce get-cost-and-usage --time-period "Start=${START},End=${END}" \
  --granularity MONTHLY --metrics UnblendedCost \
  --group-by Type=TAG,Key=Project \
  --query 'ResultsByTime[0].Groups[].[Keys[0],Metrics.UnblendedCost.Amount]' --output table

echo "== Forecast to month end"
aws ce get-cost-forecast --time-period "Start=${END},End=${NEXT_MONTH}" \
  --granularity MONTHLY --metric UNBLENDED_COST \
  --query 'Total.Amount' --output text 2>/dev/null || echo "Not enough history for a forecast yet."
