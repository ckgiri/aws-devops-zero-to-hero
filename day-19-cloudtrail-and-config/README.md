# Day 19: Audit and Compliance With CloudTrail and AWS Config

| Time | Cost | You need |
| --- | --- | --- |
| 75 minutes | First trail management events free; S3 storage cents; Config about $0.003 per recorded item and $0.001 per rule evaluation, usually under $1 for this lab | AWS CLI, an account with a few resources from earlier days |

## What you will build

An audit setup used in real accounts: a multi-Region CloudTrail trail with log file validation, AWS Config recording resource changes, four managed compliance rules, and saved queries to answer "who did what, when".

```mermaid
flowchart LR
    API[Every AWS API call] --> CT[CloudTrail aws30-trail]
    CT --> S3[(S3 aws30-audit: cloudtrail/)]
    CT --> EH[Event history: 90 days]
    RES[Resource changes] --> CFG[AWS Config recorder]
    CFG --> S3C[(S3 aws30-audit: config/)]
    CFG --> R[Rules: public S3, open SSH, unencrypted EBS, IMDSv1]
    S3 --> ATH[Athena SQL]
```

## Why it matters

When something breaks or a bill spikes, the first question is "what changed and who changed it?". CloudTrail answers who called which API. Config answers what a resource looked like at any time and whether it follows your rules. Auditors (SOC 2, ISO 27001, PCI) ask for both.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Management events | Control plane calls such as `RunInstances`, `CreateBucket`, `ConsoleLogin` |
| Data events | High-volume calls such as S3 `GetObject` or Lambda `Invoke`; off by default, extra cost |
| Event history | Free 90-day view of management events in each Region, no trail needed |
| Trail | Delivers events to S3 (and optionally CloudWatch Logs) for long-term storage |
| Log file validation | Digest files that prove logs were not changed or deleted |
| Configuration item | Config's snapshot of a resource at a moment |
| Config rule | Check that marks resources `COMPLIANT` or `NON_COMPLIANT` |
| Conformance pack | Bundle of rules for a standard, for example CIS or PCI |

## Lab

### Step 1: Deploy

```bash
./day-19-cloudtrail-and-config/scripts/deploy.sh
```

[templates/governance.yaml](templates/governance.yaml) creates the encrypted audit bucket with a policy that only lets CloudTrail and Config write, the trail, the Config recorder (daily recording to save cost) and four managed rules.

### Step 2: Make some noise

```bash
aws ec2 create-security-group --group-name aws30-audit-test --description "Day 19 test"
aws ec2 authorize-security-group-ingress --group-name aws30-audit-test \
  --protocol tcp --port 22 --cidr 0.0.0.0/0
```

### Step 3: Investigate

```bash
./day-19-cloudtrail-and-config/scripts/investigate.sh
```

[scripts/investigate.sh](scripts/investigate.sh) lists instance launches, security group changes, console sign-ins and non-compliant resources. Within about 15 minutes, `aws30-audit-test` shows as `NON_COMPLIANT` for `aws30-restricted-ssh`.

### Step 4: See the timeline

Config console, **Resources**, select `aws30-audit-test`, **Resource timeline**. You see the creation, the rule change and the CloudTrail event that made it.

### Step 5 (optional): Query with Athena

Run [queries/athena-cloudtrail.sql](queries/athena-cloudtrail.sql) in Athena to find failed API calls and the busiest writers. Athena costs $5 per TB scanned; this lab scans kilobytes.

## Verify

```bash
aws cloudtrail get-trail-status --name aws30-trail --query '{logging:IsLogging,lastDelivery:LatestDeliveryTime}'
aws cloudtrail validate-logs --trail-arn "$(aws cloudtrail describe-trails --trail-name-list aws30-trail --query 'trailList[0].TrailARN' --output text)" \
  --start-time "$(date -u -d '-2 hours' +%FT%TZ)"
```

Expected: `logging: true`, a recent delivery time, and validation reporting valid digest and log files.

## Cleanup

```bash
aws ec2 delete-security-group --group-name aws30-audit-test
./day-19-cloudtrail-and-config/scripts/cleanup.sh
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `MaxNumberOfConfigurationRecordersExceededException` | The Region already has a recorder; reuse it or deploy elsewhere |
| Trail creation fails with `InsufficientS3BucketPolicyException` | Bucket policy `aws:SourceArn` must match the trail name and Region |
| Rules show no results | Recorder not started; run `start-configuration-recorder` |
| `validate-logs` finds no digest files | Wait an hour; digests are written hourly |
| Event missing in event history | Looking in the wrong Region; IAM and console sign-in events are in `us-east-1` |

## Production notes

- Create one organization trail in a dedicated log archive account, with S3 Object Lock, so no workload account can delete logs.
- Enable Config in every account and Region through AWS Organizations, with an aggregator in the security account.
- Use automatic remediation (SSM Automation) for simple fixes such as blocking public buckets.
- Send CloudTrail to CloudWatch Logs or a SIEM and alarm on root sign-in and IAM policy changes.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [CloudTrail concepts](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/cloudtrail-concepts.html)
- [AWS Config managed rules list](https://docs.aws.amazon.com/config/latest/developerguide/managed-rules-by-aws-config.html)
- [Querying CloudTrail logs with Athena](https://docs.aws.amazon.com/athena/latest/ug/cloudtrail-logs.html)

Previous: [Day 18](../day-18-cloudwatch/README.md) · Next: [Day 20: Load balancing and Auto Scaling](../day-20-alb-and-auto-scaling/README.md)
