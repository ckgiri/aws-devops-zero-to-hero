#!/usr/bin/env bash
# find-admin-policies.sh: list customer-managed IAM policies that allow "*" on "*".
# Read-only. Needs iam:ListPolicies, iam:GetPolicy, iam:GetPolicyVersion.
set -euo pipefail

found=0
for arn in $(aws iam list-policies --scope Local --query "Policies[].Arn" --output text); do
  version=$(aws iam get-policy --policy-arn "$arn" --query Policy.DefaultVersionId --output text)
  doc=$(aws iam get-policy-version --policy-arn "$arn" --version-id "$version" \
        --query PolicyVersion.Document --output json)
  if echo "$doc" | python3 -c '
import json, sys
doc = json.load(sys.stdin)
stmts = doc["Statement"] if isinstance(doc["Statement"], list) else [doc["Statement"]]
def as_list(x): return x if isinstance(x, list) else [x]
bad = any(s.get("Effect") == "Allow" and "*" in as_list(s.get("Action", []))
          and "*" in as_list(s.get("Resource", [])) for s in stmts)
sys.exit(0 if bad else 1)
'; then
    echo "ADMIN-LIKE: $arn"
    found=$((found + 1))
  fi
done
echo "Policies allowing * on *: $found"
