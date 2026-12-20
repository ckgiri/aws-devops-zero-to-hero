<div align="center">

# AWS DevOps Zero to Hero: 30-Day Hands-On Course

**Learn AWS DevOps by building real infrastructure, one day at a time.**
From a new AWS account to CI/CD pipelines, containers on ECS and EKS, serverless, monitoring and a production-style capstone.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Docs](https://github.com/ckgiri/aws-devops-zero-to-hero/actions/workflows/docs.yml/badge.svg)](https://github.com/ckgiri/aws-devops-zero-to-hero/actions/workflows/docs.yml)
[![Code](https://github.com/ckgiri/aws-devops-zero-to-hero/actions/workflows/code.yml/badge.svg)](https://github.com/ckgiri/aws-devops-zero-to-hero/actions/workflows/code.yml)
![Days](https://img.shields.io/badge/days-30%20of%2030-brightgreen)
![Interview questions](https://img.shields.io/badge/interview%20questions-224-blueviolet)
![AWS](https://img.shields.io/badge/AWS-hands--on-FF9900?logo=amazonwebservices&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-1.10%2B-7B42BC?logo=terraform&logoColor=white)
[![GitHub stars](https://img.shields.io/github/stars/ckgiri/aws-devops-zero-to-hero?style=social)](https://github.com/ckgiri/aws-devops-zero-to-hero/stargazers)

[Start Day 1](day-01-devops-and-aws-account-setup/README.md) · [Course map](#30-day-course-map) · [Prerequisites](PREREQUISITES.md) · [Costs](COST-AND-CLEANUP.md)

</div>

---

## At a glance

| 30 | 125 | 224 | 1 | ~$5 |
| :---: | :---: | :---: | :---: | :---: |
| daily lessons | lab files: scripts, Terraform, templates, apps | interview questions with answers | capstone project for your portfolio | total AWS cost if you clean up daily |

## Contents

- [The 30-day journey](#the-30-day-journey)
- [Why this course](#why-this-course)
- [What you will have after 30 days](#what-you-will-have-after-30-days)
- [30-day course map](#30-day-course-map)
- [Short on time? Pick a track](#short-on-time-pick-a-track)
- [Modern practices, not 2019 tutorials](#modern-practices-not-2019-tutorials)
- [How to use this course](#how-to-use-this-course)
- [FAQ](#faq)

## The 30-day journey

```mermaid
flowchart LR
    W1["Week 1<br/>Account, IAM,<br/>EC2, VPC, DNS"] --> W2["Week 2<br/>S3, CloudFront,<br/>CLI, IaC, OIDC, CI"]
    W2 --> W3["Week 3<br/>CD pipelines,<br/>monitoring, audit,<br/>ALB, RDS"]
    W3 --> W4["Week 4<br/>DynamoDB, Lambda,<br/>events, Docker,<br/>ECS, EKS, KMS"]
    W4 --> W5["Week 5<br/>Cost, security,<br/>capstone,<br/>interview prep"]
```

## Why this course

Most free AWS DevOps tutorials stop at "it works on my account". Real teams expect more: no long-lived keys, private buckets, repeatable infrastructure as code, and a clean account after every experiment.

Every day of this course gives you:

- 📘 **A lesson** written in plain English, with a diagram and a short concept table.
- 🛠️ **A lab** with working scripts, policies, templates or Terraform you can run today.
- ✅ **A verify step** so you know the lab worked.
- 🧹 **A cleanup script** so your bill stays near $0.
- 💰 **A cost table** before you create anything.
- 🎯 **Interview questions** with answers, taken from real DevOps interviews.

## What you will have after 30 days

- A secure AWS account you can keep using: Identity Center sign-in, budget alerts, CloudTrail, Config and GuardDuty.
- Infrastructure as code in both CloudFormation and Terraform, with remote state and reviewed changes.
- Working pipelines: GitHub Actions with OIDC, CodeBuild, CodeDeploy and CodePipeline, each with automatic rollback.
- The same app deployed four ways: EC2, Lambda, ECS Fargate and EKS. You can explain the trade-offs.
- A [capstone project](day-30-capstone-and-interview-prep/README.md) with an architecture document, an evidence log and resume bullets.
- 224 interview answers practised out loud, including [10 troubleshooting scenarios](day-30-capstone-and-interview-prep/interview-prep/scenarios.md).

```mermaid
flowchart TB
    Dev[git push] --> GHA[GitHub Actions + OIDC]
    GHA --> ECR[(ECR)]
    GHA --> TF[Terraform plan, approve, apply]
    U[Users] --> CF[CloudFront] & ALB[ALB]
    ALB --> ECS[ECS Fargate, auto scaling]
    ECS --> RDS[(RDS PostgreSQL)]
    ECS --> SQS[SQS + DLQ] --> L[Lambda worker]
    ECS -.-> SM[Secrets Manager + KMS]
    ECS -.-> CW[CloudWatch alarms]
```

*The Day 30 capstone: every box is a skill from an earlier day.*

## Who it is for

- **Beginners** who know basic Linux and want a guided path into AWS.
- **Developers** moving into DevOps, platform or cloud engineering roles.
- **Engineers preparing** for the AWS Certified Cloud Practitioner, Solutions Architect Associate or DevOps Engineer Professional exams.
- **Job seekers** who need portfolio projects and interview practice.

## What you will learn

| Area | Skills |
| --- | --- |
| Security first | IAM Identity Center, least-privilege IAM policies, GitHub OIDC with no access keys |
| Compute | EC2, user data, IMDSv2, Session Manager instead of SSH, EBS, snapshots, golden AMIs |
| Networking | VPC design, public and private subnets, NAT, security groups, NACLs, flow logs, Route 53 |
| Storage and delivery | S3 security, versioning, lifecycle rules, CloudFront with Origin Access Control |
| Automation | AWS CLI, JMESPath, Python Boto3 |
| Infrastructure as code | CloudFormation change sets, Terraform with S3 remote state and native locking |
| CI/CD | GitHub Actions, CodeBuild, CodeDeploy, CodePipeline, Terraform plan and apply with approvals |
| Operations | CloudWatch agent, alarms, dashboards, Logs Insights, CloudTrail, AWS Config, GuardDuty |
| Data | RDS PostgreSQL with managed secrets, DynamoDB single-table design |
| Serverless and events | Lambda, API Gateway, AWS SAM, SQS with DLQ, SNS, EventBridge |
| Containers | Docker multi-stage builds, ECR, ECS Fargate with rollback, EKS Auto Mode |
| Security and cost | Secrets Manager, Parameter Store, KMS, budgets, Cost Explorer, Well-Architected |

## 30-day course map

### Week 1: Foundations, compute and networking

| Day | Lesson | What you build |
| --- | --- | --- |
| 1 | [DevOps and AWS account setup](day-01-devops-and-aws-account-setup/README.md) | A secure account with a budget alarm and CLI access through SSO |
| 2 | [IAM deep dive](day-02-iam-deep-dive/README.md) | Least-privilege policies and a script that finds admin policies |
| 3 | [EC2 fundamentals](day-03-ec2-fundamentals/README.md) | An Nginx web server reached through Session Manager, with port 22 closed |
| 4 | [EBS, AMIs and patching](day-04-ebs-amis-and-patching/README.md) | A data volume, a snapshot, a golden AMI and a patch scan |
| 5 | [VPC from scratch](day-05-vpc-from-scratch/README.md) | A two-zone VPC with public and private subnets |
| 6 | [VPC security](day-06-vpc-security/README.md) | Three-tier security groups, NACLs and VPC flow logs |
| 7 | [Route 53 DNS](day-07-route53-dns/README.md) | A private hosted zone with weighted release records |

### Week 2: Storage, automation and infrastructure as code

| Day | Lesson | What you build |
| --- | --- | --- |
| 8 | [S3 storage and security](day-08-s3-storage-and-security/README.md) | An encrypted, versioned, HTTPS-only bucket with lifecycle rules |
| 9 | [Static site with S3 and CloudFront](day-09-static-site-s3-cloudfront/README.md) | An HTTPS website served from a private bucket |
| 10 | [AWS CLI and Boto3](day-10-aws-cli-and-boto3/README.md) | JMESPath queries and a Python inventory script |
| 11 | [CloudFormation](day-11-cloudformation/README.md) | A web server stack deployed with change sets |
| 12 | [Terraform on AWS](day-12-terraform-on-aws/README.md) | Remote state in S3 and a reusable Terraform stack |
| 13 | [GitHub and OIDC](day-13-github-and-oidc/README.md) | Keyless GitHub Actions access to AWS |
| 14 | [CodeBuild](day-14-codebuild/README.md) | A CI build with unit tests and test reports |

### Week 3: CI/CD, monitoring and audit

| Day | Lesson | What you build |
| --- | --- | --- |
| 15 | [CodeDeploy](day-15-codedeploy/README.md) | An EC2 deployment with health checks and automatic rollback |
| 16 | [CodePipeline](day-16-codepipeline/README.md) | A GitHub to build to approval to deploy pipeline |
| 17 | [GitHub Actions and Terraform](day-17-github-actions-terraform/README.md) | Plan on pull requests, apply after environment approval |
| 18 | [CloudWatch](day-18-cloudwatch/README.md) | Agent metrics, log metric filters, alarms and a dashboard |
| 19 | [CloudTrail and Config](day-19-cloudtrail-and-config/README.md) | An audit trail, compliance rules and Athena queries |
| 20 | [ALB and Auto Scaling](day-20-alb-and-auto-scaling/README.md) | A self-healing web tier that scales on CPU |
| 21 | [RDS](day-21-rds/README.md) | Private PostgreSQL, snapshot restore and Multi-AZ failover |

### Week 4: Data, serverless and containers

| Day | Lesson | What you build |
| --- | --- | --- |
| 22 | [DynamoDB](day-22-dynamodb/README.md) | A single-table design with a GSI, conditional writes and TTL |
| 23 | [Lambda, API Gateway and SAM](day-23-lambda-api-gateway-sam/README.md) | A tested serverless notes API |
| 24 | [SQS, SNS and EventBridge](day-24-sqs-sns-eventbridge/README.md) | An event-driven order flow with a dead-letter queue |
| 25 | [Docker and ECR](day-25-docker-and-ecr/README.md) | A non-root image pushed to ECR from CI |
| 26 | [ECS on Fargate](day-26-ecs-fargate/README.md) | A load-balanced service with rollback and auto scaling |
| 27 | [EKS](day-27-eks/README.md) | A Kubernetes app on EKS Auto Mode with HPA |
| 28 | [Secrets Manager, Parameter Store and KMS](day-28-secrets-and-kms/README.md) | Encrypted config and envelope encryption |

### Week 5: Operate and get hired

| Day | Lesson | What you build |
| --- | --- | --- |
| 29 | [Cost, Well-Architected and GuardDuty](day-29-cost-well-architected-guardduty/README.md) | Budget alerts, a waste finder and threat detection |
| 30 | [Capstone and interview prep](day-30-capstone-and-interview-prep/README.md) | A three-tier app with a full pipeline, 40 questions, 10 scenarios, resume bullets |

⭐ **Star the repo** to save it and help others find the course.

## Short on time? Pick a track

| Track | Days | Time | For |
| --- | --- | --- | --- |
| Foundations | 1 to 9 | 9 days | New to AWS; need the core services first |
| CI/CD engineer | 1, 2, 12 to 17, 25, 26 | 10 days | Pipelines, IaC and deployments |
| Containers | 1, 2, 5, 20, 25 to 28 | 8 days | ECS and Kubernetes roles |
| Serverless | 1, 2, 22 to 24, 28 | 6 days | Event-driven and API work |
| Interview sprint | 30, then each day's `interview.md` | 1 week | Interview next week |

## Modern practices, not 2019 tutorials

| Topic | Common in older tutorials | This course |
| --- | --- | --- |
| Sign-in | Root user or IAM user access keys | IAM Identity Center with short-lived credentials |
| CI/CD to AWS | Access keys pasted into CI secrets | GitHub OIDC role limited to one repository and branch |
| Source control | AWS CodeCommit | GitHub with branch protection |
| Server access | SSH keys and open port 22 | Session Manager and IMDSv2 |
| S3 websites | Public buckets or Origin Access Identity | Private buckets with Origin Access Control |
| Terraform state | DynamoDB lock table | S3 native locking with `use_lockfile` |
| After the lab | Resources left running | Cleanup script for every day |

## How to use this course

1. **Check the setup.** Read [PREREQUISITES.md](PREREQUISITES.md). You need an AWS account, the AWS CLI v2, Git and a terminal.
2. **Protect your wallet.** Read [COST-AND-CLEANUP.md](COST-AND-CLEANUP.md) and create the budget alarm on Day 1.
3. **Do one day at a time.** Read the lesson, run the lab, run the verify step.
4. **Clean up.** Run the cleanup step before you stop for the day.
5. **Practice out loud.** Answer the `interview.md` questions before you open the answers.

```bash
git clone https://github.com/ckgiri/aws-devops-zero-to-hero.git
cd aws-devops-zero-to-hero/day-01-devops-and-aws-account-setup
```

## Repository layout

```text
day-NN-topic/
├── README.md       lesson: cost, diagram, concepts, lab, verify, cleanup, troubleshooting
├── scripts/        lab and cleanup scripts
├── ...             policies, templates, Terraform or application code
└── interview.md    interview questions with answers
```

## FAQ

<details>
<summary>Is this AWS DevOps course free?</summary>

Yes. All lessons and code are free under the MIT license. Most labs fit the AWS Free Tier, and each lesson lists its cost before you start.

</details>

<details>
<summary>How much will AWS charge me?</summary>

About $5 for the whole course if you run each cleanup step the same day. The expensive items are load balancers, NAT gateways, RDS and the EKS control plane; their lessons say so up front. Day 1 sets a budget alarm before anything else.

</details>

<details>
<summary>Can I follow along on Windows?</summary>

Yes. Use WSL with Ubuntu, or AWS CloudShell in the browser for the CLI parts. See [PREREQUISITES.md](PREREQUISITES.md).

</details>

<details>
<summary>Do I need to know AWS already?</summary>

No. Day 1 starts with a new account. Basic Linux commands and Git help.

</details>

<details>
<summary>Will this help with AWS certifications?</summary>

Yes. The labs cover topics from the Cloud Practitioner, Solutions Architect Associate and DevOps Engineer Professional exams. The course teaches hands-on skills and does not replace exam practice tests.

</details>

<details>
<summary>Terraform or CloudFormation?</summary>

Both. Day 11 teaches CloudFormation and Day 12 teaches Terraform, so you can compare them on the same kind of stack.

</details>

<details>
<summary>How long does each day take?</summary>

60 to 90 minutes for most days. Each lesson lists its time at the top.

</details>

## Contributing

Found a bug, a broken command or an outdated AWS console step? Open an issue or a pull request. See [CONTRIBUTING.md](CONTRIBUTING.md). Report security issues privately as described in [SECURITY.md](SECURITY.md).

## Support the project

If this course helps you learn AWS or land a DevOps job:

- ⭐ Star the repository so others can find it.
- 🔁 Share it with a friend who is learning cloud.
- 💬 Ask questions and share progress in [Discussions](https://github.com/ckgiri/aws-devops-zero-to-hero/discussions).

## License

[MIT](LICENSE) © C.K. Giri
