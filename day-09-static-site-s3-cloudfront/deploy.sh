#!/usr/bin/env bash
# deploy.sh: private S3 bucket + CloudFront with Origin Access Control.
set -euo pipefail
REGION=${AWS_REGION:?set AWS_REGION}
ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
BUCKET="aws30-day09-$ACCOUNT-$RANDOM"

# 1. Private bucket and content
if [ "$REGION" = "us-east-1" ]; then
  aws s3api create-bucket --bucket "$BUCKET" >/dev/null
else
  aws s3api create-bucket --bucket "$BUCKET" --create-bucket-configuration LocationConstraint="$REGION" >/dev/null
fi
aws s3api put-bucket-tagging --bucket "$BUCKET" --tagging 'TagSet=[{Key=project,Value=aws-30-days}]'
aws s3 cp site/ "s3://$BUCKET/" --recursive --content-type text/html >/dev/null

# 2. Origin Access Control
OAC_ID=$(aws cloudfront create-origin-access-control --origin-access-control-config \
  "Name=aws30-oac-$RANDOM,SigningProtocol=sigv4,SigningBehavior=always,OriginAccessControlOriginType=s3" \
  --query OriginAccessControl.Id --output text)

# 3. Distribution
sed -e "s/CALLER_REFERENCE/aws30-$(date +%s)/" -e "s/BUCKET_NAME/$BUCKET/" \
    -e "s/REGION/$REGION/" -e "s/OAC_ID/$OAC_ID/" distribution-config.json > /tmp/aws30-dist.json
read -r DIST_ID DOMAIN < <(aws cloudfront create-distribution --distribution-config file:///tmp/aws30-dist.json \
  --query "Distribution.[Id,DomainName]" --output text)

# 4. Bucket policy that trusts only this distribution
sed -e "s/BUCKET_NAME/$BUCKET/" -e "s/ACCOUNT_ID/$ACCOUNT/" -e "s/DISTRIBUTION_ID/$DIST_ID/" \
    policies/bucket-policy-oac.json > /tmp/aws30-oac-policy.json
aws s3api put-bucket-policy --bucket "$BUCKET" --policy file:///tmp/aws30-oac-policy.json

printf 'BUCKET=%s\nOAC_ID=%s\nDIST_ID=%s\nDOMAIN=%s\n' "$BUCKET" "$OAC_ID" "$DIST_ID" "$DOMAIN" | tee site-ids.env

# 5. Wait for global deployment
echo "Deploying to edge locations (5 to 15 minutes)..."
aws cloudfront wait distribution-deployed --id "$DIST_ID"
echo "Live at https://$DOMAIN"
