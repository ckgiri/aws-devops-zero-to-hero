#!/usr/bin/env bash
# Runs a CPU burn on every instance in the group through SSM Run Command.
set -euo pipefail
ASG="${1:-aws30-web}"
MINUTES="${MINUTES:-10}"

IDS="$(aws autoscaling describe-auto-scaling-groups --auto-scaling-group-names "$ASG" \
  --query 'AutoScalingGroups[0].Instances[].InstanceId' --output text)"
aws ssm send-command --document-name AWS-RunShellScript \
  --instance-ids $IDS \
  --parameters "commands=[\"timeout $((MINUTES * 60)) sha256sum /dev/zero || true\"]" \
  --query 'Command.CommandId' --output text
echo "Burning CPU on: $IDS for ${MINUTES} minutes. Watch the group scale out in 3 to 5 minutes."
