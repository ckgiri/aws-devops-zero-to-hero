#!/usr/bin/env bash
# Sends the sample events, then shows queue depths and DLQ contents.
set -euo pipefail
cd "$(dirname "$0")/.."

aws events put-events --entries file://events/orders.json \
  --query '{failed:FailedEntryCount,ids:Entries[].EventId}'

depth() {
  aws sqs get-queue-attributes --queue-url "$1" \
    --attribute-names ApproximateNumberOfMessages ApproximateNumberOfMessagesNotVisible \
    --query 'Attributes' --output json
}

Q="$(aws sqs get-queue-url --queue-name aws30-orders --query QueueUrl --output text)"
DLQ="$(aws sqs get-queue-url --queue-name aws30-orders-dlq --query QueueUrl --output text)"

echo "Waiting 4 minutes for 3 retries of the poison message..."
sleep 240
echo "Main queue:"; depth "$Q"
echo "DLQ:";        depth "$DLQ"
aws sqs receive-message --queue-url "$DLQ" --max-number-of-messages 1 --visibility-timeout 0 \
  --query 'Messages[0].Body' --output text
