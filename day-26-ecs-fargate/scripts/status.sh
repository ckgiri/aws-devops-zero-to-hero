#!/usr/bin/env bash
# Shows deployments, running tasks and the last service events.
set -euo pipefail
aws ecs describe-services --cluster aws30-cluster --services aws30-web \
  --query 'services[0].{desired:desiredCount,running:runningCount,deployments:deployments[].{status:status,rollout:rolloutState,taskDef:taskDefinition,running:runningCount}}'
aws ecs describe-services --cluster aws30-cluster --services aws30-web \
  --query 'services[0].events[:5].[createdAt,message]' --output text
