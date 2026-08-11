#!/usr/bin/env bash
# create-bucket.sh: a private, versioned, encrypted, HTTPS-only bucket with lifecycle rules.
set -euo pipefail
REGION=${AWS_REGION:?set AWS_REGION}
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
BUCKET="aws30-day08-$ACCOUNT-$RANDOM"

if [ "$REGION" = "us-east-1" ]; then
  aws s3api create-bucket --bucket "$BUCKET" >/dev/null
else
  aws s3api create-bucket --bucket "$BUCKET" \
    --create-bucket-configuration LocationConstraint="$REGION" >/dev/null
fi
aws s3api put-bucket-tagging --bucket "$BUCKET" --tagging 'TagSet=[{Key=project,Value=aws-30-days}]'

aws s3api put-public-access-block --bucket "$BUCKET" --public-access-block-configuration \
  BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled

aws s3api put-bucket-encryption --bucket "$BUCKET" --server-side-encryption-configuration \
  '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"},"BucketKeyEnabled":true}]}'

sed "s/BUCKET_NAME/$BUCKET/g" policies/deny-insecure-transport.json > /tmp/aws30-bucket-policy.json
aws s3api put-bucket-policy --bucket "$BUCKET" --policy file:///tmp/aws30-bucket-policy.json

aws s3api put-bucket-lifecycle-configuration --bucket "$BUCKET" --lifecycle-configuration file://lifecycle.json

echo "BUCKET=$BUCKET" | tee bucket-ids.env
