#!/usr/bin/env bash
# check-setup.sh: confirm the AWS CLI works with short-lived credentials.
# Usage: AWS_PROFILE=aws30 bash check-setup.sh
set -u

fail=0

if ! command -v aws >/dev/null 2>&1; then
  echo "FAIL: aws CLI not found. Install AWS CLI v2 first."
  exit 1
fi
echo "AWS CLI: $(aws --version 2>&1)"

arn=$(aws sts get-caller-identity --query Arn --output text 2>/dev/null)
if [ -z "$arn" ]; then
  echo "FAIL: not signed in. Run: aws sso login"
  exit 1
fi
echo "Caller:  $arn"

case "$arn" in
  *:root)
    echo "FAIL: signed in as root. Use your Identity Center user."
    fail=1 ;;
  *assumed-role/AWSReservedSSO_*)
    echo "OK: using short-lived SSO credentials" ;;
  *)
    echo "WARN: not an SSO role. Check how you are signed in." ;;
esac

if [ -f "$HOME/.aws/credentials" ] && grep -q "aws_access_key_id" "$HOME/.aws/credentials"; then
  echo "WARN: long-lived access keys found in ~/.aws/credentials. Delete them if unused."
else
  echo "OK: no long-lived access keys in ~/.aws/credentials"
fi

echo "Region:  $(aws configure get region || echo 'not set')"
exit $fail
