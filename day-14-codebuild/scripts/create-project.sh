#!/usr/bin/env bash
# Creates the aws30-build CodeBuild project with its service role and artifact bucket.
# Usage: GITHUB_URL=https://github.com/<you>/<repo>.git ./create-project.sh
set -euo pipefail

: "${GITHUB_URL:?Set GITHUB_URL to the clone URL of your fork}"
REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
BUCKET="aws30-artifacts-${ACCOUNT_ID}"
ROLE="aws30-codebuild-role"

aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null || {
  if [ "$REGION" = "us-east-1" ]; then
    aws s3api create-bucket --bucket "$BUCKET"
  else
    aws s3api create-bucket --bucket "$BUCKET" --create-bucket-configuration "LocationConstraint=$REGION"
  fi
}

aws iam create-role --role-name "$ROLE" --assume-role-policy-document '{
  "Version": "2012-10-17",
  "Statement": [{"Effect": "Allow", "Principal": {"Service": "codebuild.amazonaws.com"}, "Action": "sts:AssumeRole"}]
}' >/dev/null

POLICY=$(cat <<JSON
{
  "Version": "2012-10-17",
  "Statement": [
    {"Effect": "Allow", "Action": ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"],
     "Resource": "arn:aws:logs:${REGION}:${ACCOUNT_ID}:log-group:/aws/codebuild/aws30-build*"},
    {"Effect": "Allow", "Action": ["s3:PutObject", "s3:GetObject"], "Resource": "arn:aws:s3:::${BUCKET}/*"},
    {"Effect": "Allow", "Action": ["codebuild:CreateReportGroup", "codebuild:CreateReport", "codebuild:UpdateReport", "codebuild:BatchPutTestCases"],
     "Resource": "arn:aws:codebuild:${REGION}:${ACCOUNT_ID}:report-group/aws30-build-*"}
  ]
}
JSON
)
aws iam put-role-policy --role-name "$ROLE" --policy-name build --policy-document "$POLICY"

echo "Waiting for the role to propagate..."
sleep 15

aws codebuild create-project \
  --name aws30-build \
  --source "type=GITHUB,location=${GITHUB_URL},buildspec=day-14-codebuild/buildspec.yml" \
  --artifacts "type=S3,location=${BUCKET},name=aws30-build,packaging=ZIP" \
  --environment "type=LINUX_CONTAINER,image=aws/codebuild/amazonlinux-x86_64-standard:5.0,computeType=BUILD_GENERAL1_SMALL" \
  --service-role "arn:aws:iam::${ACCOUNT_ID}:role/${ROLE}" \
  --query 'project.arn' --output text
