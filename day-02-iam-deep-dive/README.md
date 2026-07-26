# Day 2: IAM Deep Dive

## Overview

IAM (Identity and Access Management) decides who can do what in your AWS account. Every action, from starting a server to reading a file, is checked against IAM rules first. Today you learn how those rules are written and evaluated. By the end of the day you can write a policy that gives exactly the access needed, and find policies that give too much.

## Theory in plain English

**The office building comparison.** Imagine your AWS account is an office building. **Users** are employees with their own badge. **Groups** are departments; a badge rule set on the department applies to everyone in it. **Roles** are visitor badges: anyone allowed to pick one up gets its access for a few hours, then it expires. Services like EC2 and Lambda use roles too, which is how a server gets permission without storing a password.

**Policies are the badge rules.** A policy is a JSON document with statements. Each statement says: **Effect** (Allow or Deny), **Action** (for example `s3:GetObject`), **Resource** (which bucket or server) and optional **Conditions** (only from this IP, only with MFA, only in this Region).

**How AWS decides.** Every request starts as denied. AWS then looks at all policies that apply:

1. If any policy says **Deny**, the answer is no. A deny always wins.
2. If some policy says **Allow** and nothing denies, the answer is yes.
3. If nothing mentions the action, the answer stays no.

**Least privilege** means giving only the permissions a job needs, no more. It is like giving a cleaner keys to the corridors, not to the safe. In practice you start small, watch which permissions are missing from error messages and CloudTrail, and add only those. Long-lived **access keys** are like copying a badge that never expires; this course avoids them and uses roles everywhere.

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | Free (IAM has no charge) | Day 1 setup |

## What you will build

- A least-privilege policy for one S3 bucket.
- A role that EC2 can assume, and a role your user can assume.
- Policy tests with the IAM policy simulator, before anything touches real data.

```mermaid
flowchart LR
    P[Principal<br/>user, role, service] -->|"Action on Resource"| E{IAM evaluation}
    E -->|explicit Deny anywhere| D[Denied]
    E -->|no Allow| D
    E -->|Allow, no Deny| A[Allowed]
```

## Why it matters

Every AWS API call is checked by IAM. Most cloud breaches involve too much access: a wildcard policy, a leaked key, a role anyone can assume. Getting IAM right early saves you from every later day becoming a security risk.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Principal | Who is calling: an IAM user, a role session, an AWS service |
| Identity-based policy | Attached to a user, group or role. Says what it may do. |
| Resource-based policy | Attached to a resource such as an S3 bucket. Says who may use it. |
| Trust policy | A resource-based policy on a role. Says who may assume the role. |
| Permissions boundary | The maximum permissions an identity can ever have |
| SCP | Service control policy in AWS Organizations. Limits whole accounts. |
| ARN | Amazon Resource Name, a unique ID like `arn:aws:s3:::my-bucket` |
| Condition | Extra checks: source IP, MFA present, tag values, time |

## How evaluation works

1. Everything starts as **implicitly denied**.
2. AWS gathers every policy that applies: SCPs, permissions boundaries, session policies, identity policies, resource policies.
3. Any **explicit Deny** ends the evaluation: denied.
4. Otherwise, the action needs an **Allow**, and nothing above it (SCP, boundary) may leave it out.

Most "Access Denied" errors come from a missing Allow or a resource ARN that does not match.

## Lab

All files are in [policies/](policies/). Set your values first:

```bash
export AWS_PROFILE=aws30
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
BUCKET=aws30-day02-$ACCOUNT_ID     # bucket names must be globally unique
```

### Step 1: Read the least-privilege policy

[policies/s3-read-only-one-bucket.json](policies/s3-read-only-one-bucket.json) allows listing one bucket and reading its objects. Note the two different resources: the bucket ARN for `ListBucket`, the object ARN (`/*`) for `GetObject`.

Fill in the bucket name and validate the JSON:

```bash
sed "s/BUCKET_NAME/$BUCKET/g" policies/s3-read-only-one-bucket.json > /tmp/read-policy.json
python3 -m json.tool /tmp/read-policy.json > /dev/null && echo "valid JSON"
```

### Step 2: Create a role EC2 can assume

[policies/trust-ec2.json](policies/trust-ec2.json) lets the EC2 service assume the role.

```bash
aws iam create-role --role-name aws30-s3-reader \
  --assume-role-policy-document file://policies/trust-ec2.json \
  --tags Key=project,Value=aws-30-days
aws iam put-role-policy --role-name aws30-s3-reader \
  --policy-name s3-read-only --policy-document file:///tmp/read-policy.json
```

### Step 3: Test before you trust

```bash
ROLE_ARN=arn:aws:iam::$ACCOUNT_ID:role/aws30-s3-reader
aws iam simulate-principal-policy --policy-source-arn $ROLE_ARN \
  --action-names s3:ListBucket s3:GetObject s3:PutObject s3:DeleteBucket \
  --resource-arns arn:aws:s3:::$BUCKET arn:aws:s3:::$BUCKET/report.csv \
  --query "EvaluationResults[].[EvalActionName,EvalResourceName,EvalDecision]" --output text
```

### Step 4: A role you assume, only with MFA

[policies/trust-account-with-mfa.json](policies/trust-account-with-mfa.json) lets principals in your account assume the role only if they signed in with MFA. Your Identity Center session counts as MFA-authenticated when Identity Center enforces MFA.

```bash
sed "s/ACCOUNT_ID/$ACCOUNT_ID/g" policies/trust-account-with-mfa.json > /tmp/trust-mfa.json
aws iam create-role --role-name aws30-readonly-auditor \
  --assume-role-policy-document file:///tmp/trust-mfa.json \
  --tags Key=project,Value=aws-30-days
aws iam attach-role-policy --role-name aws30-readonly-auditor \
  --policy-arn arn:aws:iam::aws:policy/ReadOnlyAccess

aws sts assume-role --role-arn arn:aws:iam::$ACCOUNT_ID:role/aws30-readonly-auditor \
  --role-session-name day02 --query "AssumedRoleObject.Arn" --output text
```

### Step 5: Find over-broad policies

Run [scripts/find-admin-policies.sh](scripts/find-admin-policies.sh). It lists customer-managed policies that allow `*` on `*`.

```bash
bash scripts/find-admin-policies.sh
```

## Verify

```text
valid JSON
s3:ListBucket     arn:aws:s3:::aws30-day02-<account-id>             allowed
s3:GetObject      arn:aws:s3:::aws30-day02-<account-id>/report.csv  allowed
s3:PutObject      arn:aws:s3:::aws30-day02-<account-id>/report.csv  implicitDeny
s3:DeleteBucket   arn:aws:s3:::aws30-day02-<account-id>             implicitDeny
```

The simulator also prints the cross combinations (for example `GetObject` on the bucket ARN), which show `implicitDeny`. That is expected: the ARN does not match.

If `assume-role` fails with `AccessDenied`, your session may not carry MFA context. Check that Identity Center requires MFA at sign-in.

## Cleanup

```bash
aws iam delete-role-policy --role-name aws30-s3-reader --policy-name s3-read-only
aws iam delete-role --role-name aws30-s3-reader
aws iam detach-role-policy --role-name aws30-readonly-auditor \
  --policy-arn arn:aws:iam::aws:policy/ReadOnlyAccess
aws iam delete-role --role-name aws30-readonly-auditor
```

## Troubleshooting

| Error | Cause |
| --- | --- |
| `MalformedPolicyDocument` | JSON error, or a placeholder not replaced |
| `ListBucket` denied but `GetObject` works | `ListBucket` needs the bucket ARN without `/*` |
| `EntityAlreadyExists` | You ran the lab before. Clean up, then retry. |
| `assume-role` denied | Trust policy principal or MFA condition does not match |

## Production notes

- Prefer AWS managed policies only as a starting point. Narrow them with IAM Access Analyzer's policy generation from real CloudTrail activity.
- Use permissions boundaries when developers may create roles, so they cannot create a role stronger than themselves.
- Use SCPs to block dangerous actions account-wide, such as leaving the organization or disabling CloudTrail. [policies/deny-outside-allowed-regions.json](policies/deny-outside-allowed-regions.json) is an example that blocks regional services outside two regions, while leaving global services (IAM, CloudFront, Route 53) working.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [IAM policy evaluation logic](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_evaluation-logic.html)
- [IAM roles](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles.html)
- [IAM Access Analyzer](https://docs.aws.amazon.com/IAM/latest/UserGuide/what-is-access-analyzer.html)

Previous: [Day 1](../day-01-devops-and-aws-account-setup/README.md) · Next: [Day 3: EC2](../day-03-ec2-fundamentals/README.md)
