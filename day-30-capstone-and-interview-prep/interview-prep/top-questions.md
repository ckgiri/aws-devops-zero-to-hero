# 40 Frequent AWS DevOps Interview Questions

Short answers to say out loud. The day in brackets has the full lesson.

## IAM and security

1. **Role or user?** Roles give temporary credentials to people, services and CI; users with keys are a last resort. (Days 1, 2)
2. **How is an IAM request evaluated?** Explicit deny wins, then an allow is needed from identity or resource policies, within SCPs and permission boundaries. (Day 2)
3. **What is least privilege in practice?** Start narrow, use Access Analyzer and CloudTrail to see what is used, add only what errors show. (Day 2)
4. **How does CI reach AWS without keys?** OIDC: GitHub issues a token, STS exchanges it for a role restricted by repository and branch. (Day 13)
5. **Where do secrets go?** Secrets Manager or Parameter Store, encrypted with KMS, injected at runtime. (Day 28)

## Compute and networking

1. **Security group or NACL?** Security groups are stateful and attach to interfaces; NACLs are stateless subnet filters with allow and deny. (Day 6)
2. **Public or private subnet?** A public subnet routes to an internet gateway; private subnets reach out through NAT or endpoints. (Day 5)
3. **How do you reach a private instance?** Session Manager, no SSH or bastion. (Day 3)
4. **Why IMDSv2?** Session tokens block SSRF attacks that steal instance credentials. (Day 3)
5. **ALB or NLB?** ALB for HTTP routing, NLB for TCP, UDP, static IPs and extreme throughput. (Day 20)
6. **How does Auto Scaling decide?** Target tracking on a metric such as CPU, plus health checks that replace failures. (Day 20)
7. **VPC endpoints: why?** Private access to AWS services without NAT, cheaper for heavy S3 or ECR traffic. (Days 5, 30)

## Storage and data

1. **How do you secure an S3 bucket?** Block Public Access, default encryption, HTTPS-only policy, versioning, least-privilege access. (Day 8)
2. **How do you serve a private bucket as a website?** CloudFront with Origin Access Control. (Day 9)
3. **Multi-AZ or read replica?** Multi-AZ for failover, replicas for read scaling. (Day 21)
4. **How do you recover deleted rows?** Point-in-time restore to a new instance. (Day 21)
5. **When DynamoDB?** Known access patterns, key lookups, huge or spiky scale. (Day 22)
6. **What is a hot partition?** One key getting most traffic; fix with better key design. (Day 22)

## Infrastructure as code

1. **Terraform or CloudFormation?** Terraform for multi-provider and a large module ecosystem; CloudFormation for native AWS with no state to manage. (Days 11, 12)
2. **Where does Terraform state live?** S3 with encryption, versioning and `use_lockfile` locking. (Day 12)
3. **What is drift and how do you find it?** Real resources differ from code; `terraform plan` or CloudFormation drift detection. (Days 11, 12)
4. **How do you review infrastructure changes?** Plan in the pull request, apply after approval through a protected environment. (Day 17)

## CI/CD

1. **CI or CD?** CI builds and tests every change; CD releases it automatically or after approval. (Days 14 to 17)
2. **How do you deploy without downtime?** Rolling with health checks, or blue/green, with automatic rollback. (Days 15, 20, 26)
3. **What goes in a buildspec?** Phases (install, pre_build, build, post_build), artifacts, reports, cache. (Day 14)
4. **What does a CodeDeploy appspec do?** Maps files and runs lifecycle hooks such as ValidateService. (Day 15)
5. **How do you roll back a bad release?** Circuit breaker or alarm-based rollback, redeploy the last good artifact. (Days 15, 26)

## Containers

1. **How do you shrink an image?** Slim base, multi-stage build, `.dockerignore`. (Day 25)
2. **Why immutable tags?** A tag always means the same image, so rollbacks are exact. (Day 25)
3. **Task role or execution role?** Execution role pulls images and logs; task role is for app code. (Day 26)
4. **ECS or EKS?** ECS for simplicity, EKS for Kubernetes APIs and ecosystem. (Days 26, 27)
5. **Readiness or liveness probe?** Readiness controls traffic; liveness restarts containers. (Day 27)

## Serverless and events

1. **What is a cold start?** First call into a new Lambda environment; reduce with smaller packages or provisioned concurrency. (Day 23)
2. **SQS, SNS or EventBridge?** Queue, fan-out push, content-based routing. (Day 24)
3. **Why a DLQ?** Keeps failed messages for inspection instead of retrying forever. (Day 24)

## Operations

1. **Memory metrics on EC2?** Install the CloudWatch agent. (Day 18)
2. **How do you alert on log errors?** Metric filter plus alarm. (Day 18)
3. **Who deleted a resource?** CloudTrail event history or Athena on trail logs. (Day 19)
4. **How do you control cost?** Budgets, tags, waste cleanup, right-sizing, Savings Plans, Spot. (Day 29)
5. **What are the Well-Architected pillars?** Operational excellence, security, reliability, performance, cost, sustainability. (Day 29)
