# Day 11: Infrastructure as Code With CloudFormation

## Overview

Infrastructure as code means describing servers, networks and permissions in text files instead of clicking. CloudFormation is AWS's built-in tool for this. Today you write a template, deploy it as a stack and preview changes before they happen. By the end you can create and delete a whole environment with one command.

Clicking in the console cannot be reviewed, repeated or rolled back. A template can be code-reviewed, deployed the same way to dev and prod, and deleted cleanly. CloudFormation is AWS's native IaC tool; it also sits underneath CDK, SAM (Day 23) and many AWS services.

## How it works

### Infrastructure as code

Clicking in the console works once. Doing it again in another account, exactly the same way, is hard. Six months later, nobody remembers why a setting was chosen.

**Infrastructure as code (IaC)** fixes this. You describe resources in text files, keep them in Git, review changes in pull requests and let a tool create the real resources. The files are the documentation, and running them again gives the same result.

### What a template looks like

A CloudFormation template is YAML (or JSON) with a few main sections:

```yaml
AWSTemplateFormatVersion: "2010-09-09"
Description: One private S3 bucket

Parameters:
  Environment:
    Type: String
    AllowedValues: [dev, prod]

Resources:
  DataBucket:
    Type: AWS::S3::Bucket
    Properties:
      BucketName: !Sub aws30-${Environment}-${AWS::AccountId}
      VersioningConfiguration:
        Status: Enabled

Outputs:
  BucketName:
    Value: !Ref DataBucket
```

- **Parameters** are inputs, so one template works for dev and prod.
- **Resources** are what to create. `DataBucket` is a logical name used inside the template.
- **Outputs** show useful values after deployment.

### Intrinsic functions

| Function | What it does | Example |
| --- | --- | --- |
| `!Ref` | Returns a resource's main ID or a parameter's value | `!Ref DataBucket` gives the bucket name |
| `!GetAtt` | Returns another attribute | `!GetAtt DataBucket.Arn` |
| `!Sub` | Builds a string with variables | `!Sub arn:aws:s3:::${DataBucket}/*` |
| `!If`, `!Equals` | Conditions | Create something only in prod |

When one resource refers to another, CloudFormation knows the order: it creates the bucket before anything that uses its ARN.

### Stacks and updates

Deploying a template creates a **stack**, which tracks every resource it made. When you change the template and update the stack, each change is one of three kinds:

| Change type | Effect | Example |
| --- | --- | --- |
| No interruption | Changed in place | Adding a tag |
| Some interruption | Resource restarts | Changing an instance type |
| Replacement | Old resource deleted, new one created | Renaming a bucket |

Replacement can delete data. A **change set** shows the change type for every resource before you approve it.

### Try it: deploy, change and delete a stack

Save the template above as `bucket.yaml`, then:

```bash
aws cloudformation deploy --stack-name aws30-try --template-file bucket.yaml \
  --parameter-overrides Environment=dev
aws cloudformation describe-stacks --stack-name aws30-try --query 'Stacks[0].Outputs'
```

Change `Status: Enabled` to `Status: Suspended` and create a change set to see what would happen:

```bash
aws cloudformation deploy --stack-name aws30-try --template-file bucket.yaml \
  --parameter-overrides Environment=dev --no-execute-changeset
aws cloudformation list-change-sets --stack-name aws30-try
```

The console's **Change sets** tab shows `Modify` with replacement `False`. Delete everything with one command:

```bash
aws cloudformation delete-stack --stack-name aws30-try
```

### Key terms

| Term | Plain meaning |
| --- | --- |
| Template | YAML or JSON describing resources |
| Stack | One deployed copy of a template |
| Parameters | Inputs that change per deployment, such as environment |
| Conditions | `if` logic, such as a bigger instance in prod |
| Intrinsic functions | `!Ref`, `!GetAtt`, `!Sub`, `!If`: values resolved at deploy time |
| Change set | A preview of what an update will add, modify or replace |
| Drift | Differences between the template and the real resources |
| Rollback | On failure, CloudFormation returns the stack to the last good state |

### Common beginner mistakes

- Editing stack resources by hand. The template no longer matches reality (drift).
- Changing a property that forces replacement on a database. Always read the change set.
- Hard-coding account IDs and Regions. Use `${AWS::AccountId}` and `${AWS::Region}`.
- Deleting a stack whose bucket still has objects; empty it first.

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | CloudFormation itself is free for AWS resources. The stack creates one `t3.micro`: free tier or a few cents. | Days 3 and 10 |

## What you will build

The Day 3 web server, rebuilt as a [CloudFormation template](templates/web-server.yaml). You deploy it through a **change set** so you see every change before it happens, update it, detect drift, and delete the whole stack with one command.

```mermaid
flowchart LR
    T[web-server.yaml in Git] --> CS[Change set<br/>review the diff]
    CS -->|execute| S[Stack aws30-web]
    S --> R1[IAM role + profile]
    S --> R2[Security group]
    S --> R3[Launch template, IMDSv2]
    S --> R4[EC2 instance]
    S -.->|detect drift| D[Manual console changes]
```

## Read the template first

[templates/web-server.yaml](templates/web-server.yaml) is about 100 lines. Points to notice:

- `LatestUbuntuAmi` uses an **SSM parameter type**, so the AMI ID is never hard-coded and stays current.
- `IsProd` picks `t3.small` or `t3.micro` with `!If`.
- The launch template forces **IMDSv2**.
- No SSH rule; the role enables **Session Manager**.
- `!Sub` puts the stack name into user data and outputs.

## Lab

```bash
export AWS_PROFILE=aws30 AWS_REGION=ap-south-1
cd day-11-cloudformation
```

### Step 1: Validate

```bash
aws cloudformation validate-template --template-body file://templates/web-server.yaml \
  --query "Parameters[].ParameterKey"
```

For deeper checks, install [cfn-lint](https://github.com/aws-cloudformation/cfn-lint): `pip install cfn-lint && cfn-lint templates/web-server.yaml`.

### Step 2: Create through a change set

```bash
bash deploy.sh dev
```

[deploy.sh](deploy.sh) creates a change set, prints the planned changes, asks for confirmation, executes it and waits. The template creates IAM resources, so it passes `--capabilities CAPABILITY_IAM`; CloudFormation demands that you acknowledge this.

### Step 3: Update and read the diff

```bash
bash deploy.sh prod
```

The change set shows `Modify` on the instance with `Replacement: Conditional` for `InstanceType`. For EC2, an instance type change needs a stop and start, not a new instance. Always read the `Replacement` column: `True` means the resource will be deleted and recreated, with a new ID and data loss for anything stored on it.

### Step 4: Create drift and detect it

Add a rule to the security group by hand, then:

```bash
SG=$(aws cloudformation describe-stack-resource --stack-name aws30-web \
  --logical-resource-id WebSecurityGroup --query "StackResourceDetail.PhysicalResourceId" --output text)
aws ec2 authorize-security-group-ingress --group-id $SG --protocol tcp --port 8080 --cidr 0.0.0.0/0

DRIFT_ID=$(aws cloudformation detect-stack-drift --stack-name aws30-web --query StackDriftDetectionId --output text)
sleep 20
aws cloudformation describe-stack-resource-drifts --stack-name aws30-web \
  --stack-resource-drift-status-filters MODIFIED \
  --query "StackResourceDrifts[].[LogicalResourceId,StackResourceDriftStatus]" --output text
```

Fix drift by changing the template (if the change was right) or by re-deploying (if it was wrong). Never leave both versions of the truth.

## Verify

```bash
aws cloudformation describe-stacks --stack-name aws30-web --query "Stacks[0].Outputs" --output table
curl -s "$(aws cloudformation describe-stacks --stack-name aws30-web \
  --query "Stacks[0].Outputs[?OutputKey=='WebsiteUrl'].OutputValue" --output text)"
```

```text
<h1>Deployed by CloudFormation stack aws30-web (prod)</h1>
```

User data runs only at first boot, so after the update the page may still say `dev`. That is a real lesson: configuration changes on running servers need a rebuild or a configuration tool.

Drift detection prints `WebSecurityGroup MODIFIED`.

## Cleanup

```bash
aws cloudformation delete-stack --stack-name aws30-web
aws cloudformation wait stack-delete-complete --stack-name aws30-web
```

One command removes every resource the stack created, in the right order. Resources you added by hand (the extra security group rule) go with the group.

## Troubleshooting

| Problem | Cause |
| --- | --- |
| `InsufficientCapabilitiesException` | Add `--capabilities CAPABILITY_IAM` |
| Stack in `ROLLBACK_COMPLETE` | First create failed. Read events, delete the stack, fix, create again. |
| `UPDATE_ROLLBACK_FAILED` | A resource could not return to its old state. Fix the cause, then `continue-update-rollback`. |
| Find the real error | `aws cloudformation describe-stack-events --stack-name aws30-web --query "StackEvents[?contains(ResourceStatus,'FAILED')].[LogicalResourceId,ResourceStatusReason]" --output text` |

## Production notes

- Turn on **termination protection** and a **stack policy** for production stacks.
- Use **StackSets** to deploy guardrails (CloudTrail, Config, budgets) to every account.
- Prefer AWS CDK if your team writes TypeScript or Python; it generates CloudFormation.
- Run `cfn-lint` and `cfn-guard` in CI before any deploy.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [CloudFormation user guide](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/Welcome.html)
- [Change sets](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-changesets.html)
- [Update behaviours of stack resources](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-updating-stacks-update-behaviors.html)
- [Drift detection](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-stack-drift.html)

Previous: [Day 10](../day-10-aws-cli-and-boto3/README.md) · Next: [Day 12: Terraform on AWS](../day-12-terraform-on-aws/README.md)
