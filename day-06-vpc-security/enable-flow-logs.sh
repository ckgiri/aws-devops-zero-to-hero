#!/usr/bin/env bash
# enable-flow-logs.sh: VPC flow logs to CloudWatch Logs with 3-day retention.
set -euo pipefail
: "${VPC_ID:?source day-05 vpc-ids.env first}"
LOG_GROUP=/aws30/vpc-flow-logs

aws logs create-log-group --log-group-name "$LOG_GROUP" --tags project=aws-30-days
aws logs put-retention-policy --log-group-name "$LOG_GROUP" --retention-in-days 3

ROLE_ARN=$(aws iam create-role --role-name aws30-flow-logs \
  --assume-role-policy-document file://policies/flow-logs-trust.json \
  --tags Key=project,Value=aws-30-days --query Role.Arn --output text)
aws iam put-role-policy --role-name aws30-flow-logs --policy-name write-logs \
  --policy-document file://policies/flow-logs-write.json
sleep 10

FL_ID=$(aws ec2 create-flow-logs --resource-type VPC --resource-ids "$VPC_ID" \
  --traffic-type ALL --log-destination-type cloud-watch-logs \
  --log-group-name "$LOG_GROUP" --deliver-logs-permission-arn "$ROLE_ARN" \
  --tag-specifications 'ResourceType=vpc-flow-log,Tags=[{Key=project,Value=aws-30-days}]' \
  --query "FlowLogIds[0]" --output text)
echo "FLOW_LOG_ID=$FL_ID" | tee flowlog-ids.env
