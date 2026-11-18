#!/usr/bin/env bash
# Enables GuardDuty (30-day free trial), creates sample findings and lists them by severity.
set -euo pipefail

DETECTOR="$(aws guardduty list-detectors --query 'DetectorIds[0]' --output text)"
if [ "$DETECTOR" = "None" ]; then
  DETECTOR="$(aws guardduty create-detector --enable --finding-publishing-frequency FIFTEEN_MINUTES \
    --query DetectorId --output text)"
  echo "GuardDuty enabled: detector $DETECTOR"
fi

aws guardduty create-sample-findings --detector-id "$DETECTOR"
sleep 10

aws guardduty list-findings --detector-id "$DETECTOR" \
  --finding-criteria '{"Criterion":{"severity":{"Gte":7}}}' \
  --sort-criteria AttributeName=severity,OrderBy=DESC --max-results 10 \
  --query FindingIds --output text |
  xargs -r aws guardduty get-findings --detector-id "$DETECTOR" \
    --query 'Findings[].[Severity,Type,Title]' --output table --finding-ids
