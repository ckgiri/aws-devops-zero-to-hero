#!/usr/bin/env bash
# Empties the artifact bucket, then deletes the aws30-pipeline stack.
set -euo pipefail

BUCKET="$(aws cloudformation describe-stacks --stack-name aws30-pipeline \
  --query "Stacks[0].Outputs[?OutputKey=='ArtifactBucketName'].OutputValue" --output text 2>/dev/null || true)"
if [ -n "$BUCKET" ] && [ "$BUCKET" != "None" ]; then
  aws s3 rm "s3://${BUCKET}" --recursive
fi
aws cloudformation delete-stack --stack-name aws30-pipeline
aws cloudformation wait stack-delete-complete --stack-name aws30-pipeline
echo "Pipeline deleted. Delete the GitHub connection in the console if you no longer need it."
echo "Run day-15-codedeploy/scripts/cleanup.sh to remove the EC2 target."
