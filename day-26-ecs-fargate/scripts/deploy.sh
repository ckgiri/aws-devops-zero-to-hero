#!/usr/bin/env bash
# Deploys the ECS service into the default VPC.
# Usage: IMAGE_URI=<account>.dkr.ecr.<region>.amazonaws.com/aws30-web:<tag> [APP_VERSION=v1] [APP_COLOR=#232f3e] ./deploy.sh
set -euo pipefail
: "${IMAGE_URI:?Set IMAGE_URI to an image pushed on Day 25}"
cd "$(dirname "$0")/.."

VPC_ID="$(aws ec2 describe-vpcs --filters Name=is-default,Values=true --query 'Vpcs[0].VpcId' --output text)"
SUBNETS="$(aws ec2 describe-subnets --filters Name=vpc-id,Values="$VPC_ID" Name=default-for-az,Values=true \
  --query 'Subnets[].SubnetId' --output text | tr '\t' ',')"

aws cloudformation deploy \
  --stack-name aws30-ecs \
  --template-file templates/ecs-service.yaml \
  --capabilities CAPABILITY_IAM \
  --parameter-overrides \
    "VpcId=${VPC_ID}" \
    "SubnetIds=${SUBNETS}" \
    "ImageUri=${IMAGE_URI}" \
    "AppVersion=${APP_VERSION:-v1}" \
    "AppColor=${APP_COLOR:-#232f3e}"

aws cloudformation describe-stacks --stack-name aws30-ecs \
  --query "Stacks[0].Outputs[?OutputKey=='Url'].OutputValue" --output text
