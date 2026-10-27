#!/usr/bin/env bash
# Moves messages from the DLQ back to the source queue after you fix the bug.
set -euo pipefail
DLQ_ARN="$(aws sqs get-queue-attributes \
  --queue-url "$(aws sqs get-queue-url --queue-name aws30-orders-dlq --query QueueUrl --output text)" \
  --attribute-names QueueArn --query Attributes.QueueArn --output text)"
aws sqs start-message-move-task --source-arn "$DLQ_ARN" --query TaskHandle --output text
