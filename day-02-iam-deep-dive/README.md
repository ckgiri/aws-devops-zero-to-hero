# Day 2: IAM Deep Dive

## Overview

IAM (Identity and Access Management) decides who can do what in your AWS account. Every action, from starting a server to reading a file, is checked against IAM rules first. Today you learn how those rules are written and evaluated. By the end of the day you can write a policy that gives exactly the access needed, and find policies that give too much.

## How it works

### Who can do what

Every request to AWS, from a click in the console to a line in a script, is checked by IAM first. IAM answers one question: is this person or program allowed to do this action on this resource?

### Users, groups and roles

- A **user** is one person or program with permanent sign-in details.
- A **group** is a set of users. Permissions given to the group apply to everyone in it.
- A **role** is a set of permissions that someone can borrow for a short time. When the time is up, the access ends.

Roles are the safest option and this course uses them everywhere. An EC2 server, a Lambda function and a GitHub pipeline all get their permissions from roles, so no password is ever stored on them.

### What a policy looks like

Permissions are written as **policies** in JSON. Here is a small one:

```json
{
  "Effect": "Allow",
  "Action": "s3:GetObject",
  "Resource": "arn:aws:s3:::my-reports/*"
}
```

Read it as a sentence: *allow reading files from the `my-reports` bucket*. Each statement has an effect (Allow or Deny), one or more actions, the resources they apply to and, optionally, conditions such as "only with MFA".

### How AWS decides

AWS starts from **no**. Then it reads every policy that applies:

1. If any policy says **Deny**, the answer is no. Deny always wins.
2. Otherwise, if a policy says **Allow**, the answer is yes.
3. If no policy mentions the action, the answer stays no.

### Least privilege

Give each person or program only the permissions its job needs. Start small. When something fails with `AccessDenied`, the error tells you which permission is missing, and you add just that one. This keeps mistakes and attacks small.

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | Free (IAM has no charge) | Day 1 setup |

### ARNs: the full name of a resource

Every AWS resource has an **ARN** (Amazon Resource Name). Policies use ARNs to say exactly which resources they cover.

```text
arn:aws:s3:::my-reports/2026/july.csv
arn:aws:ec2:us-east-1:111122223333:instance/i-0abc123def456
│   │   │   │         │            └ the resource
│   │   │   │         └ account ID
│   │   │   └ Region (empty for global services like S3 and IAM)
│   │   └ service
│   └ partition (aws)
└ always "arn"
```

A `*` is a wildcard. `arn:aws:s3:::my-reports/*` means every object in the `my-reports` bucket.

### Identity policies and resource policies

- An **identity policy** is attached to a user, group or role. It says what *that identity* may do.
- A **resource policy** is attached to a resource, such as an S3 bucket. It says *who* may use that resource, and can include other AWS accounts.

For a request inside one account, an Allow in either place is enough, unless something denies it. A role also has a **trust policy**: a resource policy that says who may borrow the role.

### Conditions make rules smarter

Conditions add "only if" to a statement:

```json
{
  "Effect": "Deny",
  "Action": "*",
  "Resource": "*",
  "Condition": {
    "StringNotEquals": { "aws:RequestedRegion": ["ap-south-1", "us-east-1"] }
  }
}
```

Read it as: *deny everything outside the two Regions we use*. Other common conditions check MFA (`aws:MultiFactorAuthPresent`), source IP (`aws:SourceIp`) or tags (`aws:ResourceTag/project`).

### Managed and inline policies

| Type | What it is | When to use |
| --- | --- | --- |
| AWS managed | Written and updated by AWS, such as `ReadOnlyAccess` | Quick starts and common job roles |
| Customer managed | Written by you, reusable across identities | Most real permissions |
| Inline | Embedded in one identity, deleted with it | Rare, one-off cases |

### Try it: test a policy before using it

You can ask IAM what a policy would allow without risking anything. The **policy simulator** does this, and so does this CLI command, run in CloudShell:

```bash
aws iam simulate-custom-policy \
  --policy-input-list '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"s3:GetObject","Resource":"arn:aws:s3:::my-reports/*"}]}' \
  --action-names s3:GetObject s3:DeleteObject \
  --resource-arns arn:aws:s3:::my-reports/july.csv \
  --query 'EvaluationResults[].[EvalActionName,EvalDecision]' --output table
```

Expected result:

```text
------------------------------------
|       SimulateCustomPolicy       |
+------------------+---------------+
|  s3:GetObject    |  allowed      |
|  s3:DeleteObject |  implicitDeny |
+------------------+---------------+
```

`implicitDeny` means no statement allowed it, so the default "no" applies. Change the policy to `"Action": "s3:*"`, run it again, and watch `DeleteObject` become `allowed`. That is exactly how over-broad policies sneak in.

### Common beginner mistakes

- Using `"Action": "*"` and `"Resource": "*"` to "just make it work". It grants everything.
- Forgetting that the bucket ARN (`arn:aws:s3:::my-reports`) and the object ARN (`arn:aws:s3:::my-reports/*`) are different. Listing needs the first; reading files needs the second.
- Attaching policies to individual users instead of groups or roles. It becomes impossible to review.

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
