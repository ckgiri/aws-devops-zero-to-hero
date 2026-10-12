# Day 10: AWS CLI Mastery and Python boto3

## Overview

Clicking in the console is fine for learning, but real work needs automation. The AWS CLI runs AWS commands from a terminal, and Boto3 does the same from Python. Today you learn to ask AWS precise questions and write small scripts that act on the answers. By the end you can produce an inventory or stop tagged servers with one command.

The console is fine for looking. Automation needs the API. The AWS CLI is the fastest way to ask questions of an account, and boto3 is what you reach for when a question needs loops, logic or reports. Both use the same credentials chain, so nothing new to secure.

## How it works

### Every click is an API call

When you click **Launch instance** in the console, your browser sends a request to the EC2 API. The CLI and SDKs send the same requests. So anything you can click, you can also type, script, repeat and run in a pipeline.

### How the CLI finds your credentials

The CLI looks in this order and uses the first credentials it finds:

1. Options on the command, such as `--profile admin`.
2. Environment variables, such as `AWS_PROFILE` or `AWS_REGION`.
3. Profiles in `~/.aws/config`, including SSO profiles from Day 1.
4. The IAM role of the machine it runs on (EC2, ECS, Lambda, CloudShell).

With Identity Center you run `aws sso login --profile admin` once a day and everything works for the next few hours.

### Reading CLI output

AWS answers in JSON. The CLI can show it in three formats:

```bash
aws ec2 describe-regions --output table
aws ec2 describe-regions --output text
aws ec2 describe-regions --output json
```

Use `table` for reading, `text` for shell scripts, `json` for other programs.

### Asking precise questions with `--query`

`--query` uses a small language called JMESPath to pick only what you need. Some patterns:

| Query | Gives you |
| --- | --- |
| `Reservations[].Instances[].InstanceId` | All instance IDs |
| `Reservations[].Instances[].[InstanceId,State.Name]` | ID and state, side by side |
| `Reservations[].Instances[?State.Name=='running'].InstanceId` | Only running instances |
| `Reservations[].Instances[].Tags[?Key=='Name'].Value \| []` | The Name tags |
| `length(Reservations[].Instances[])` | How many instances |

Compare a full `aws ec2 describe-instances` (hundreds of lines) with:

```bash
aws ec2 describe-instances \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType,State.Name,Tags[?Key==`Name`].Value|[0]]' \
  --output table
```

### Boto3: the same, in Python

```python
import boto3

ec2 = boto3.client("ec2")
paginator = ec2.get_paginator("describe_instances")
for page in paginator.paginate(Filters=[{"Name": "instance-state-name", "Values": ["running"]}]):
    for reservation in page["Reservations"]:
        for instance in reservation["Instances"]:
            print(instance["InstanceId"], instance["InstanceType"])
```

The **paginator** matters. Many AWS calls return results in pages of, say, 100. Without a paginator your script works in a small test account and silently misses resources in a big one.

### Try it: a five-minute inventory

In CloudShell:

```bash
aws s3 ls                                                   # your buckets
aws ec2 describe-instances --query 'length(Reservations[].Instances[])'
aws iam list-roles --query 'Roles[?starts_with(RoleName, `aws30`)].RoleName' --output text
aws resourcegroupstaggingapi get-resources --tag-filters Key=project,Values=aws-30-days \
  --query 'ResourceTagMappingList[].ResourceARN' --output text
```

The last command lists everything tagged for this course in the current Region. That is exactly how cleanup and cost scripts find resources safely.

### Key terms

| Term | Plain meaning |
| --- | --- |
| `--query` | Client-side filter using JMESPath, applied to the JSON response |
| `--filters` | Server-side filter: AWS returns less data, faster |
| `--output` | `json`, `text`, `table` or `yaml` |
| Paginator | Fetches all pages of a long result for you |
| Waiter | Polls until a resource reaches a state, such as `instance-running` |
| Credential chain | Order the SDK looks for credentials: env vars, SSO/profile, container role, instance role |
| `--dry-run` | Checks permissions for an EC2 action without performing it |

### Common beginner mistakes

- Hard-coding access keys in scripts. Use profiles or roles.
- Forgetting `--region` or `AWS_REGION` and looking at the wrong Region.
- Not paginating, so scripts miss resources.
- Running destructive scripts without a filter. Always filter by tag and print first, act second.

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | Free: every command here is read-only, except the optional stop script | Day 1, Python 3.10+ |

## What you will build

- A set of CLI queries you will use every day: filtering, sorting, counting, waiting.
- `inventory.py`: a read-only scan of EC2 instances and S3 buckets across all regions, flagging untagged instances.
- `stop_tagged_instances.py`: stops lab instances by tag, with a dry run by default.

## Lab

```bash
export AWS_PROFILE=aws30 AWS_REGION=ap-south-1
aws sso login
cd day-10-aws-cli-and-boto3
```

### Part 1: CLI queries

Work through [cli/query-examples.sh](cli/query-examples.sh) line by line. Three patterns cover most daily needs:

```bash
# Pick fields and rename the Name tag
--query "Reservations[].Instances[].[InstanceId, Tags[?Key=='Name']|[0].Value]"

# Filter on a value
--query "Volumes[?State=='available'].VolumeId"

# Sort and take the newest
--query "sort_by(Images, &CreationDate)[-1].ImageId"
```

Prefer `--filters` when the API supports it: the server sends less data.

### Part 2: boto3 inventory

```bash
python3 -m pip install -r python/requirements.txt
python3 python/inventory.py --regions ap-south-1 us-east-1
python3 python/inventory.py --tag project=aws-30-days
```

[python/inventory.py](python/inventory.py) shows the habits worth copying:

- A `Session` that follows the normal credential chain. No keys in code.
- Paginators, so accounts with thousands of instances work.
- `describe_regions(AllRegions=False)` to scan only regions enabled for the account.
- A clear message when credentials are missing.

### Part 3: Safe automation

```bash
python3 python/stop_tagged_instances.py --tag project=aws-30-days          # dry run
python3 python/stop_tagged_instances.py --tag project=aws-30-days --apply  # really stop
```

Any script that changes resources should default to a dry run and print what it would do.

## Verify

```text
REGION          INSTANCE              TYPE        STATE     NAME
ap-south-1      i-0abc123example      t3.micro    running   aws30-web

BUCKETS
  aws30-day08-<account-id>-12345 (ap-south-1)
```

With no lab resources running, the instance table is empty. That is a good result.

> The Python scripts were syntax-checked with `py_compile` on Python 3.10. They were not run against a live account while writing this lesson. Report problems through an issue.

## Cleanup

Nothing is created, except what `--apply` stops. Stopped instances still bill for EBS; terminate lab instances with the day's cleanup script.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| `NoCredentialsError` or `Token has expired` | `aws sso login` |
| `AuthFailure` in one region | The region is not enabled for your account; pass `--regions` |
| `UnauthorizedOperation` on `--dry-run` | That is the permission check failing: you lack the permission |
| `--query` returns `null` | Path is wrong. Run without `--query` and read the JSON shape first. |

## Production notes

- Set `AWS_RETRY_MODE=adaptive` and `AWS_MAX_ATTEMPTS=10` for scripts that make many calls; they back off on throttling.
- Run scheduled automation as a Lambda function or ECS task with its own role, not from a laptop.
- For anything that creates infrastructure, use Terraform or CloudFormation (Days 11 and 12), not scripts.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [AWS CLI: filtering output with --query](https://docs.aws.amazon.com/cli/latest/userguide/cli-usage-filter.html)
- [boto3 documentation](https://boto3.amazonaws.com/v1/documentation/api/latest/index.html)
- [boto3 credentials](https://boto3.amazonaws.com/v1/documentation/api/latest/guide/credentials.html)
- [JMESPath tutorial](https://jmespath.org/tutorial.html)

Previous: [Day 9](../day-09-static-site-s3-cloudfront/README.md) · Next: [Day 11: CloudFormation](../day-11-cloudformation/README.md)
