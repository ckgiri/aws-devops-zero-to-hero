# Capstone Architecture and Decisions

## Requirements

| Requirement | Target |
| --- | --- |
| Availability | Survives the loss of one Availability Zone |
| Deploys | Several times a day, no downtime, automatic rollback |
| Security | No long-lived keys, private data tier, encrypted data, audit trail |
| Recovery | Database restore point within 5 minutes (RPO), service back within 30 minutes (RTO) |
| Cost | Under $10 for a one-day build; documented monthly estimate for a real run |

## Tiers

| Tier | Service | Why |
| --- | --- | --- |
| Edge | CloudFront + private S3 with OAC | Caches static files near users, HTTPS, bucket stays private |
| Web entry | Application Load Balancer in public subnets | Health checks, path routing, TLS termination |
| App | ECS Fargate in private subnets | No servers to patch, simpler than Kubernetes for one service |
| Async | SQS with DLQ, Lambda worker | Slow work leaves the request path; failures are kept for inspection |
| Data | RDS PostgreSQL, private, encrypted | Relational data with managed backups and point-in-time restore |
| Secrets | Secrets Manager + KMS | Rotated database credentials, audited decrypts |
| Delivery | GitHub Actions + OIDC + Terraform + ECR | Reviewed changes, no stored keys, repeatable infrastructure |
| Operations | CloudWatch, CloudTrail, Config, GuardDuty, Budgets | See problems, audit changes, detect threats, control cost |

## Decisions and trade-offs

| Decision | Chosen | Alternative | Reason |
| --- | --- | --- | --- |
| Container platform | ECS Fargate | EKS | One team, one service: less to run. EKS if the company already runs Kubernetes |
| Outbound internet for private tasks | VPC endpoints for ECR, S3, Logs, Secrets Manager | NAT gateway | Endpoints are cheaper for this traffic and keep it on the AWS network; NAT is simpler |
| Database | RDS PostgreSQL single-AZ for the build, Multi-AZ for production | Aurora Serverless v2 | Lowest cost for a lab; Aurora for spiky load or faster failover |
| IaC | Terraform | CloudFormation or CDK | Same tool across clouds and SaaS; state in S3 with native locking |
| Deploy strategy | ECS rolling with circuit breaker | Blue/green | Simple and safe; blue/green adds test traffic before shifting |
| Secrets delivery | ECS `secrets` field | Fetch in code | No code change, rotation needs a task restart; fetch with cache for live rotation |

## Failure modes

| Failure | What happens |
| --- | --- |
| One task crashes | ALB health check fails, ECS replaces the task |
| One AZ goes down | ALB routes to tasks in the other AZ; ECS starts replacements there; Multi-AZ RDS fails over |
| Bad release | Circuit breaker rolls back; alarms notify |
| Worker bug | Messages retry 3 times, then wait in the DLQ; alarm fires; redrive after the fix |
| Leaked credentials | None to leak from CI (OIDC); GuardDuty flags unusual API use |
| Cost spike | Budget alert at 50% and 80%; `find-waste.sh` finds the cause |

## Monthly cost estimate (us-east-1, always-on, small)

| Item | Approximate USD per month |
| --- | --- |
| ALB | 18 |
| 2 Fargate tasks (0.25 vCPU, 0.5 GB) | 18 |
| RDS db.t4g.micro single-AZ, 20 GB | 15 |
| VPC interface endpoints (4 × 2 AZs) | 58 |
| CloudFront, S3, SQS, Lambda, logs | 5 |
| Secrets Manager, KMS | 2 |
| **Total** | **about 116** |

Replacing interface endpoints with one NAT gateway (about $33 plus data) lowers the total to about $90. The trade-off is documented above. Check current prices with the [AWS Pricing Calculator](https://calculator.aws/).
