#!/usr/bin/env bash
set -euo pipefail
aws dynamodb update-table --table-name aws30-orders --no-deletion-protection-enabled >/dev/null
aws dynamodb delete-table --table-name aws30-orders >/dev/null
aws dynamodb wait table-not-exists --table-name aws30-orders
echo "Table aws30-orders deleted."
