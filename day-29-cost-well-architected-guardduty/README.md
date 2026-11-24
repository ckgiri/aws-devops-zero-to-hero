# Day 29: Cost Optimization, Well-Architected and GuardDuty

## Overview

Two problems grow quietly in every AWS account: cost and security threats. AWS Budgets and Cost Explorer show where money goes, and GuardDuty watches for attacks. The Well-Architected Framework gives a checklist for good design. Today you set alerts, hunt for waste, turn on threat detection and review everything you built.

Cloud bills grow quietly: a forgotten NAT gateway costs about $32 a month, an unattached volume keeps billing, and logs kept forever add up. Security threats are just as quiet. DevOps engineers are expected to own both, and the AWS Well-Architected Framework is the shared language for reviewing systems in design reviews and interviews.

## How it works

### Where money goes in a typical account

| Item | Why it costs more than expected |
| --- | --- |
| EC2 and RDS left running | Billed every hour, even when idle |
| NAT gateway | About $32 a month each, plus a charge per GB processed |
| Load balancers | Hourly charge with or without traffic |
| Public IPv4 addresses | $0.005 per hour each, about $3.60 a month |
| EBS volumes and snapshots | Billed until deleted, even after the instance is gone |
| CloudWatch Logs | Ingestion plus storage forever without retention |
| Data transfer | Traffic out to the internet and between zones |

Most surprise bills come from one of these, left behind after a test.

### Seeing your costs

- **Bills** show the final monthly charge by service and Region.
- **Cost Explorer** shows charts by day, service, Region or tag, and a forecast.
- **Cost allocation tags** let you group costs by your own tags, such as `project=aws-30-days`, after you activate them in Billing.
- **Budgets** send email when actual or forecast spend crosses a threshold.
- **Cost Anomaly Detection** alerts you when spend jumps unusually.

### Ways to pay less

| Technique | Typical saving | When |
| --- | --- | --- |
| Delete unused resources | 100% of their cost | Always first |
| Right-size (smaller instance or Lambda memory) | 20 to 50% | Low CPU and memory use |
| gp2 to gp3 volumes | About 20% | Any gp2 volume |
| Graviton (arm64) | About 20% | Code that runs on ARM |
| Savings Plans | Up to about 70% | Steady usage for 1 or 3 years |
| Spot | Up to 90% | Work that can be interrupted |
| Schedules | Up to 70% for dev | Turn off dev resources at night |

### Security monitoring with GuardDuty

GuardDuty reads data AWS already has (CloudTrail, VPC flow logs, DNS queries) and reports suspicious activity as **findings**:

| Example finding | What it means |
| --- | --- |
| `UnauthorizedAccess:IAMUser/InstanceCredentialExfiltration` | Credentials from an instance used outside AWS |
| `CryptoCurrency:EC2/BitcoinTool.B!DNS` | An instance contacting crypto-mining pools |
| `Recon:EC2/PortProbeUnprotectedPort` | Someone scanning an open port |
| `Policy:IAMUser/RootCredentialUsage` | The root user was used |

Severity runs from low (1 to 3.9) to high (7 to 8.9) and critical (9 to 10). GuardDuty only reports; you decide what to do, or automate it with EventBridge.

### The Well-Architected Framework

AWS's checklist for good design has six pillars: operational excellence, security, reliability, performance efficiency, cost optimization and sustainability. Each pillar is a list of questions, such as "How do you protect your data at rest?". The free **Well-Architected Tool** in the console walks you through them.

### Try it: what did this course cost you?

In the console, open **Billing and Cost Management, Cost Explorer**:

1. Set the date range to the months you studied.
2. Set **Granularity** to Daily and **Group by** to Service.
3. Find the tallest bars. They usually line up with the days that used load balancers, NAT, RDS or EKS.
4. Change **Group by** to **Tag: project** (after activating the tag) to see the course's share.

Then list leftovers from the CLI:

```bash
aws resourcegroupstaggingapi get-resources --tag-filters Key=project,Values=aws-30-days \
  --query 'ResourceTagMappingList[].ResourceARN' --output text
```

### Key terms

| Term | Plain meaning |
| --- | --- |
| AWS Budgets | Alerts when actual or forecast spend passes a threshold; can also run actions |
| Cost Explorer | Charts and API for cost by service, account, Region or tag |
| Cost allocation tags | Tags you activate in Billing so costs can be grouped by them |
| Savings Plans and Reserved Instances | 1 or 3 year commitments for up to about 70% off steady usage |
| Spot | Spare capacity at up to 90% off, can be reclaimed with 2 minutes notice |
| Compute Optimizer | Recommends right-sized instances, volumes, Lambda memory |
| GuardDuty | Managed threat detection from CloudTrail, VPC flow logs and DNS logs |
| Well-Architected pillars | Operational excellence, security, reliability, performance, cost, sustainability |

### Common beginner mistakes

- Relying on the free tier without a budget alarm.
- Deleting instances but leaving volumes, snapshots and Elastic IPs.
- Buying Savings Plans before knowing the steady baseline.
- Turning on GuardDuty and never looking at the findings.

| Time | Cost | You need |
| --- | --- | --- |
| 60 minutes | Budgets: first 2 free. Cost Explorer API $0.01 per call. GuardDuty 30-day free trial | AWS CLI, billing access (Day 1) |

## What you will build

The habits that keep an AWS account cheap and safe: a budget with three alerts, a cost report by service and by tag, a read-only script that finds common waste, GuardDuty threat detection with sample findings, and a Well-Architected review of everything you built.

```mermaid
flowchart LR
    B[Budget aws30-monthly $10] -->|50%, 80%, forecast 100%| E[Email]
    CE[Cost Explorer] --> R[cost-report.sh: by service, by project tag]
    W[find-waste.sh] --> F[Unattached EBS, idle IPs, NAT, old snapshots, no-retention logs]
    GD[GuardDuty] -->|CloudTrail, VPC flow logs, DNS| FI[Findings by severity]
    WA[Well-Architected checklist] --> D30[Day 30 capstone review]
```

## Lab

### Step 1: Budget alerts

```bash
ALERT_EMAIL=you@example.com ./day-29-cost-well-architected-guardduty/scripts/budget.sh
```

[scripts/budget.sh](scripts/budget.sh) uses [budgets/budget.json](budgets/budget.json) and adds alerts at 50% and 80% of actual spend and 100% of forecast spend.

### Step 2: Where does the money go?

In Billing, **Cost allocation tags**, activate `project` (it takes up to 24 hours to appear). Then:

```bash
./day-29-cost-well-architected-guardduty/scripts/cost-report.sh
```

### Step 3: Find waste

```bash
./day-29-cost-well-architected-guardduty/scripts/find-waste.sh
```

[scripts/find-waste.sh](scripts/find-waste.sh) only reads. Review each item and delete what you do not need. The last section lists anything still tagged `project=aws-30-days` from earlier days.

### Step 4: Threat detection

```bash
./day-29-cost-well-architected-guardduty/scripts/guardduty.sh
```

[scripts/guardduty.sh](scripts/guardduty.sh) turns on GuardDuty, generates sample findings (marked `[SAMPLE]`) and lists the high-severity ones, such as an EC2 instance talking to a known command-and-control server or credentials used from an unusual location.

### Step 5: Well-Architected review

Go through [well-architected-checklist.md](well-architected-checklist.md). Each line points to the day that taught it. Optionally, run a formal review in the **AWS Well-Architected Tool** console (free).

## Verify

```bash
aws budgets describe-budgets --account-id "$(aws sts get-caller-identity --query Account --output text)" \
  --query 'Budgets[].{name:BudgetName,limit:BudgetLimit.Amount,actual:CalculatedSpend.ActualSpend.Amount}'
aws guardduty list-detectors
```

Expected: the `aws30-monthly` budget and one detector ID.

## Cleanup

Keep the budget and GuardDuty if this is an account you will keep using; they are cheap protection. Otherwise:

```bash
./day-29-cost-well-architected-guardduty/scripts/cleanup.sh
```

GuardDuty starts charging after the 30-day trial.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `AccessDeniedException` from Cost Explorer or Budgets | Turn on IAM access to billing in the account settings (root user, once) |
| Cost by tag shows only `project$` | The tag is not activated yet, or resources were untagged |
| Forecast fails | Cost Explorer needs some history; new accounts wait a few days |
| No budget emails | Thresholds not reached yet; actual spend updates up to 3 times a day |
| GuardDuty shows no findings | Sample findings take a minute; real findings need real activity |

## Production notes

- Tag everything (`project`, `environment`, `owner`) and enforce tags with SCPs or tag policies.
- Buy Savings Plans only for steady baseline usage after a month of data.
- Turn on Cost Anomaly Detection for alerts on unusual spend.
- Enable GuardDuty and Security Hub in every account and Region through AWS Organizations, with a delegated security account.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [AWS Well-Architected Framework](https://docs.aws.amazon.com/wellarchitected/latest/framework/welcome.html)
- [Managing costs with AWS Budgets](https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-managing-costs.html)
- [Amazon GuardDuty finding types](https://docs.aws.amazon.com/guardduty/latest/ug/guardduty_finding-types-active.html)

Previous: [Day 28](../day-28-secrets-and-kms/README.md) · Next: [Day 30: Capstone and interview prep](../day-30-capstone-and-interview-prep/README.md)
