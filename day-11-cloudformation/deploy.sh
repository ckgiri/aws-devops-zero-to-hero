#!/usr/bin/env bash
# deploy.sh: create or update the aws30-web stack through a reviewed change set.
# Usage: bash deploy.sh dev|prod
set -euo pipefail
ENVIRONMENT=${1:-dev}
STACK=aws30-web
CS="aws30-$(date +%Y%m%d%H%M%S)"

if aws cloudformation describe-stacks --stack-name "$STACK" >/dev/null 2>&1; then
  TYPE=UPDATE
else
  TYPE=CREATE
fi

aws cloudformation create-change-set --stack-name "$STACK" --change-set-name "$CS" \
  --change-set-type "$TYPE" --template-body file://templates/web-server.yaml \
  --parameters ParameterKey=Environment,ParameterValue="$ENVIRONMENT" \
  --capabilities CAPABILITY_IAM --tags Key=project,Value=aws-30-days >/dev/null

if ! aws cloudformation wait change-set-create-complete --stack-name "$STACK" --change-set-name "$CS"; then
  aws cloudformation describe-change-set --stack-name "$STACK" --change-set-name "$CS" \
    --query StatusReason --output text
  aws cloudformation delete-change-set --stack-name "$STACK" --change-set-name "$CS"
  exit 1
fi

echo "Planned changes ($TYPE, environment=$ENVIRONMENT):"
aws cloudformation describe-change-set --stack-name "$STACK" --change-set-name "$CS" \
  --query "Changes[].ResourceChange.[Action,LogicalResourceId,ResourceType,Replacement]" --output table

read -r -p "Execute this change set? [y/N] " answer
if [ "$answer" != "y" ]; then
  aws cloudformation delete-change-set --stack-name "$STACK" --change-set-name "$CS"
  echo "Cancelled."
  exit 0
fi

aws cloudformation execute-change-set --stack-name "$STACK" --change-set-name "$CS"
if [ "$TYPE" = CREATE ]; then
  aws cloudformation wait stack-create-complete --stack-name "$STACK"
else
  aws cloudformation wait stack-update-complete --stack-name "$STACK"
fi
aws cloudformation describe-stacks --stack-name "$STACK" --query "Stacks[0].Outputs" --output table
