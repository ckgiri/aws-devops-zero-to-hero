#!/usr/bin/env bash
# Loads sample items and runs the access patterns the table was designed for.
set -euo pipefail
cd "$(dirname "$0")/.."

aws dynamodb batch-write-item --request-items file://data/items.json >/dev/null

echo "== 1. Get one customer's profile (GetItem, 0.5 RCU)"
aws dynamodb get-item --table-name aws30-orders \
  --key '{"pk": {"S": "CUSTOMER#asha"}, "sk": {"S": "PROFILE"}}' --query Item

echo "== 2. All orders of a customer, newest first (Query on the partition)"
aws dynamodb query --table-name aws30-orders \
  --key-condition-expression 'pk = :c AND begins_with(sk, :o)' \
  --expression-attribute-values '{":c": {"S": "CUSTOMER#asha"}, ":o": {"S": "ORDER#"}}' \
  --no-scan-index-forward --query 'Items[].[sk.S, status.S, total.N]' --output table

echo "== 3. All PENDING orders across customers (Query on the GSI)"
aws dynamodb query --table-name aws30-orders --index-name status-created_at \
  --key-condition-expression '#s = :p' \
  --expression-attribute-names '{"#s": "status"}' \
  --expression-attribute-values '{":p": {"S": "PENDING"}}' \
  --query 'Items[].[pk.S, created_at.S, total.N]' --output table

echo "== 4. Ship an order only if it is still PENDING (conditional write)"
aws dynamodb update-item --table-name aws30-orders \
  --key '{"pk": {"S": "CUSTOMER#li"}, "sk": {"S": "ORDER#2026-07-05#1004"}}' \
  --update-expression 'SET #s = :shipped' \
  --condition-expression '#s = :pending' \
  --expression-attribute-names '{"#s": "status"}' \
  --expression-attribute-values '{":shipped": {"S": "SHIPPED"}, ":pending": {"S": "PENDING"}}' \
  --return-values UPDATED_NEW --query Attributes

echo "== 5. Run it again: the condition now fails, which protects against double shipping"
aws dynamodb update-item --table-name aws30-orders \
  --key '{"pk": {"S": "CUSTOMER#li"}, "sk": {"S": "ORDER#2026-07-05#1004"}}' \
  --update-expression 'SET #s = :shipped' \
  --condition-expression '#s = :pending' \
  --expression-attribute-names '{"#s": "status"}' \
  --expression-attribute-values '{":shipped": {"S": "SHIPPED"}, ":pending": {"S": "PENDING"}}' ||
  echo "ConditionalCheckFailedException, as expected"

echo "== 6. Scan reads the whole table (avoid in production)"
aws dynamodb scan --table-name aws30-orders --select COUNT --return-consumed-capacity TOTAL \
  --query '{items:Count,capacity:ConsumedCapacity.CapacityUnits}'
