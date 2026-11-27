#!/usr/bin/env bash
# Creates a customer-managed KMS key, a secret encrypted with it, and three parameters.
set -euo pipefail

KEY_ID="$(aws kms create-key --description "aws30 application data key" \
  --tags TagKey=project,TagValue=aws-30-days --query KeyMetadata.KeyId --output text)"
aws kms create-alias --alias-name alias/aws30-app --target-key-id "$KEY_ID"
aws kms enable-key-rotation --key-id "$KEY_ID"
echo "KMS key $KEY_ID (alias/aws30-app), yearly rotation on."

PASSWORD="$(aws secretsmanager get-random-password --password-length 32 \
  --exclude-punctuation --query RandomPassword --output text)"
aws secretsmanager create-secret --name aws30/app/db \
  --kms-key-id alias/aws30-app \
  --secret-string "{\"username\":\"app_user\",\"password\":\"${PASSWORD}\",\"host\":\"db.example.internal\",\"port\":5432}" \
  --query ARN --output text
unset PASSWORD

aws ssm put-parameter --name /aws30/app/log_level --type String --value INFO --overwrite >/dev/null
aws ssm put-parameter --name /aws30/app/feature_new_checkout --type String --value false --overwrite >/dev/null
aws ssm put-parameter --name /aws30/app/api_key --type SecureString --key-id alias/aws30-app \
  --value "demo-$(date +%s)" --overwrite >/dev/null
echo "Parameters under /aws30/app created."
