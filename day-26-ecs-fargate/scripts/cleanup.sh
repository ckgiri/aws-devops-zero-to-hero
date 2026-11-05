#!/usr/bin/env bash
set -euo pipefail
aws cloudformation delete-stack --stack-name aws30-ecs
aws cloudformation wait stack-delete-complete --stack-name aws30-ecs
echo "ECS stack deleted. The ECR repository from Day 25 is kept for Day 27."
