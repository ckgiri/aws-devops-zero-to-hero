# Day 30: Capstone Project and Interview Prep

## Overview

Today you bring the whole course together. The capstone is a production-style three-tier application, delivered by a pipeline, monitored, secured and costed, built from the pieces of earlier days. You also prepare to explain it in interviews with questions, scenarios and resume bullets. By the end you have a portfolio project and the words to talk about it.

Hiring managers ask "tell me about something you built". A single project that connects networking, compute, data, CI/CD, security, monitoring and cost, with your own decisions and trade-offs, beats a list of certificates. Read [capstone/architecture.md](capstone/architecture.md) for the full design and decisions.

## How it works

### How the course fits together

Each day added one building block. The capstone connects them:

| Layer | Pieces | From days |
| --- | --- | --- |
| Account and access | Identity Center, IAM roles, OIDC for CI | 1, 2, 13 |
| Network | VPC, public and private subnets, security groups | 5, 6 |
| Edge | CloudFront, ALB, Route 53 | 7, 9, 20 |
| Compute | ECS Fargate, Lambda | 23, 26 |
| Data | RDS, S3, DynamoDB, SQS | 8, 21, 22, 24 |
| Delivery | GitHub Actions, Terraform, ECR | 12, 17, 25 |
| Operations | CloudWatch, CloudTrail, Config, GuardDuty, Budgets | 18, 19, 29 |
| Secrets | Secrets Manager, KMS | 28 |

### Following one request through the system

```text
1. User opens https://shop.example.com
2. Route 53 answers with the CloudFront and ALB addresses
3. CloudFront serves images and scripts from the edge
4. ALB receives /api/orders and forwards it to a healthy ECS task
5. The task reads its database password from Secrets Manager (at start)
6. It writes the order to RDS and sends an "order placed" message to SQS
7. It answers the user straight away
8. A Lambda worker picks up the message and sends the confirmation email
9. CloudWatch records the request, its latency and any error
```

Being able to tell this story, and say what happens when step 4, 6 or 8 fails, is what interviews test.

### Following one change through the system

```text
1. Developer opens a pull request
2. GitHub Actions runs tests, builds the image, runs terraform plan
3. Reviewer reads the code and the plan, approves, merges
4. Workflow pushes the image to ECR (tagged with the commit)
5. Environment approval, then terraform apply and an ECS deployment
6. ECS starts new tasks, checks health, drains old ones
7. Alarms watch errors; the circuit breaker rolls back if tasks fail
```

### How to approach design questions

1. Ask about requirements: users, traffic, data, availability, budget.
2. Start simple: one Region, two zones, managed services.
3. Draw the request path, then the change path.
4. Name the trade-offs you chose (cost against availability, simplicity against flexibility).
5. Explain failure: what breaks, how you notice, how it recovers.

### Try it: draw it from memory

Before reading the capstone architecture document, take a blank page and draw:

1. The boxes for the request path above, with arrows.
2. Which subnets each box lives in (public or private).
3. Which security group allows traffic into each box, and from where.

Then compare with [capstone/architecture.md](capstone/architecture.md). Anything you missed is the day to revisit. Repeat in a week; most people can draw it fully on the second try.

### Common beginner mistakes

- Building everything at once. Build and check one layer at a time.
- Skipping the evidence log; in interviews, real numbers beat general claims.
- Leaving the capstone running. It costs about $4 a day; destroy it the same evening.
- Memorizing answers instead of understanding the request and change paths.

| Time | Cost | You need |
| --- | --- | --- |
| 4 to 6 hours (spread over a weekend) | About $1 to $2 if you build it in one day and destroy it that evening | Days 1 to 29 |

## What you will build

A production-style three-tier application assembled from the course, delivered by a pipeline, monitored, secured and costed. You also prepare to talk about it in interviews, which is where the project pays off.

```mermaid
flowchart TB
    Dev[git push] --> GHA[GitHub Actions: test, build, scan]
    GHA -->|OIDC| ECR[(ECR aws30-web)]
    GHA -->|OIDC, environment production| TF[Terraform plan and apply]
    U[Users] --> CF[CloudFront + S3 static assets]
    U --> ALB[ALB HTTPS]
    subgraph VPC[VPC: 2 AZs]
        ALB --> ECS[ECS Fargate service, auto scaling]
        ECS --> RDS[(RDS PostgreSQL, Multi-AZ optional)]
        ECS --> SQS[SQS + DLQ] --> L[Lambda worker]
    end
    ECS -.-> SM[Secrets Manager + KMS]
    ECS & ALB & RDS -.-> CW[CloudWatch dashboard + alarms]
    CT[CloudTrail + Config + GuardDuty] -.-> VPC
```

## The build, step by step

Each step reuses a day you already did. Build in order; check the result before moving on.

| Step | What | Reuse | Done when |
| --- | --- | --- | --- |
| 1 | Budget and alerts | Day 29 `budget.sh` | Budget email confirmed |
| 2 | Network: VPC with public and private subnets in 2 AZs | Day 5 script or Terraform | Subnets and route tables exist |
| 3 | Security groups: ALB, app, database | Day 6 | Database accepts only the app group |
| 4 | Database: RDS PostgreSQL with managed secret | Day 21 Terraform | `connect.sh` works from inside the VPC |
| 5 | Image: build and push the app | Day 25 | Image in ECR, scan clean |
| 6 | Service: ECS Fargate behind ALB | Day 26 template, private subnets | URL returns the app |
| 7 | Async work: queue, DLQ, Lambda worker | Day 24 | Messages processed, DLQ alarm in place |
| 8 | Static assets on CloudFront | Day 9 | Assets served with HTTPS |
| 9 | Pipeline: tests, image build, Terraform plan on PR, apply after approval | Days 17, 25 | A merged PR changes production |
| 10 | Observability: dashboard, alarms on 5xx, latency, CPU, DLQ | Day 18 | Alarms fire in a test |
| 11 | Audit and threats: CloudTrail, Config, GuardDuty | Days 19, 29 | Rules evaluate, detector on |
| 12 | Review: Well-Architected checklist and cost report | Day 29 | Checklist filled in |
| 13 | Destroy everything, then run `find-waste.sh` | All cleanup scripts | Nothing tagged `project=aws-30-days` remains |

Use [capstone/runbook.md](capstone/runbook.md) to record evidence (screenshots, commands, numbers) as you go.

## Make it yours

Pick one or two extensions and write down why:

- Replace ECS with EKS (Day 27) and deploy with Argo CD.
- Add Route 53 with a custom domain and an ACM certificate (Day 7).
- Add a blue/green deployment with automatic rollback on alarms.
- Add AWS WAF to the ALB and CloudFront.
- Run the database on Aurora Serverless v2 and compare cost.

## Interview prep

| File | What it gives you |
| --- | --- |
| [interview-prep/top-questions.md](interview-prep/top-questions.md) | 40 frequent AWS DevOps questions with short answers, linked to days |
| [interview-prep/scenarios.md](interview-prep/scenarios.md) | 10 troubleshooting and design scenarios, answered step by step |
| [interview-prep/resume-and-story.md](interview-prep/resume-and-story.md) | Resume bullets for this project and a 2-minute project story |
| [interview.md](interview.md) | Questions interviewers ask about capstone projects |

Practice out loud. Explain one diagram from memory each day for a week.

## Verify

- The app answers through the ALB, and a deliberate bad release rolls back.
- A pull request shows a Terraform plan; the merge waits for approval.
- An alarm emailed you during a test.
- The cost report shows spend by `project` tag.
- After teardown, `find-waste.sh` and Tag Editor show no resources tagged `project=aws-30-days`.

## Cleanup

Run cleanup in reverse order of creation: pipeline, ECS, Lambda and queues, CloudFront, RDS, VPC. Then:

```bash
./day-29-cost-well-architected-guardduty/scripts/find-waste.sh
```

## Further reading

- [AWS Architecture Center](https://aws.amazon.com/architecture/)
- [AWS Prescriptive Guidance](https://aws.amazon.com/prescriptive-guidance/)
- [AWS Certified DevOps Engineer Professional exam guide](https://aws.amazon.com/certification/certified-devops-engineer-professional/)

Previous: [Day 29](../day-29-cost-well-architected-guardduty/README.md) · Back to the [course home](../README.md)
