# Resume Bullets and Project Story

## Resume bullets

Replace the numbers with your own from the [runbook](../capstone/runbook.md). Only claim what you built.

- Built a three-tier application on AWS (ALB, ECS Fargate, RDS PostgreSQL, SQS, Lambda) across two Availability Zones, defined entirely in Terraform.
- Designed a GitHub Actions pipeline with OIDC (no stored keys) that plans Terraform on pull requests and applies after environment approval; merge-to-production time of **N minutes**.
- Achieved zero-downtime releases with ECS rolling deployments and a circuit breaker that automatically rolled back a failed release in **N minutes**.
- Added CloudWatch dashboards and alarms on 5xx errors, latency and DLQ depth; reduced time to detect a broken worker to **N minutes**.
- Secured the platform with least-privilege IAM, KMS-encrypted secrets in Secrets Manager, private subnets, CloudTrail, AWS Config rules and GuardDuty.
- Kept the build under **$N** with budgets, tagging, VPC endpoint versus NAT analysis and a teardown script.

## The 2-minute project story (STAR)

**Situation.** I wanted to prove I could run a real workload on AWS end to end, not just pass exams.

**Task.** Build a highly available web app with automated, safe deployments, security and cost control.

**Action.** I designed a VPC across two zones, ran the app on ECS Fargate behind an ALB, used RDS PostgreSQL with secrets in Secrets Manager, and moved slow work to SQS and Lambda with a dead-letter queue. All infrastructure is Terraform, changed through pull requests. GitHub Actions uses OIDC roles: read-only for plans, a narrow role for applies behind an approval.

**Result.** Releases take N minutes with no downtime. A broken release rolled back automatically. Killing a task caused no failed requests. I documented the trade-offs, for example VPC endpoints versus a NAT gateway, and a monthly cost estimate.

**Follow-ups to prepare:** What would you do differently? How would it scale to 10 times the traffic? What broke while you built it?

## Talking about trade-offs

Interviewers look for "I chose X over Y because Z". Prepare three from [architecture.md](../capstone/architecture.md):

1. ECS over EKS, and when you would switch.
2. VPC endpoints over NAT, with the cost numbers.
3. Rolling deployments over blue/green, and what blue/green would add.
