# Day 11: Infrastructure as Code With CloudFormation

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

## Why it matters

Clicking in the console cannot be reviewed, repeated or rolled back. A template can be code-reviewed, deployed the same way to dev and prod, and deleted cleanly. CloudFormation is AWS's native IaC tool; it also sits underneath CDK, SAM (Day 23) and many AWS services.

## Core concepts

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
