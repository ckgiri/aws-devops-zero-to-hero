#!/usr/bin/env bash
set -euo pipefail
aws cloudformation delete-stack --stack-name aws30-monitoring
aws cloudformation wait stack-delete-complete --stack-name aws30-monitoring
echo "Monitoring stack deleted. Terminate the instance with the cleanup script of the day you launched it."
