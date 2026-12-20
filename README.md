<div align="center">

# AWS DevOps Zero to Hero in 30 Days

**Learn AWS and DevOps from scratch, one day at a time. Free, hands-on and beginner friendly.**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Days](https://img.shields.io/badge/lessons-30-brightgreen)
![Level](https://img.shields.io/badge/level-beginner%20to%20job%20ready-orange)
[![GitHub stars](https://img.shields.io/github/stars/ckgiri/aws-devops-zero-to-hero?style=social)](https://github.com/ckgiri/aws-devops-zero-to-hero/stargazers)

[**Start Day 1 →**](day-01-devops-and-aws-account-setup/README.md)

</div>

---

## What is this?

A free course that takes you from "I have never used AWS" to "I can build, deploy and run real applications on AWS".

You spend about an hour a day for 30 days. Each day you read a short lesson, follow step-by-step instructions to build something real, and then delete it so you do not pay for it.

No prior AWS knowledge is needed. If you can use a terminal and edit a text file, you can do this course.

## Who is it for?

- Students and beginners who want to learn cloud computing.
- Developers who want to move into DevOps or cloud jobs.
- Anyone preparing for AWS certifications or DevOps interviews.

## What you need

- A computer with a terminal (Windows, Mac or Linux). On Windows, use WSL. Details in [PREREQUISITES.md](PREREQUISITES.md).
- An AWS account. Day 1 shows you how to create one safely.
- About 1 hour a day.
- A few dollars. The whole course costs around $5 if you follow the cleanup steps. See [COST-AND-CLEANUP.md](COST-AND-CLEANUP.md).

## How each day works

Every lesson follows the same simple pattern:

| Step | What you do |
| --- | --- |
| 1. Overview | Read what the service is and why it matters |
| 2. How it works | Learn the idea in plain words, with pictures and examples |
| 3. Try it | A short hands-on warm-up |
| 4. Lab | Build something real, step by step |
| 5. Verify | Check that it worked |
| 6. Cleanup | Delete everything so you are not charged |
| 7. Interview questions | Test yourself with real interview questions and answers |

## The 30 days

### Week 1: AWS basics

| Day | You learn | You build |
| --- | --- | --- |
| 1 | [What DevOps and AWS are](day-01-devops-and-aws-account-setup/README.md) | A safe AWS account with a spending alert |
| 2 | [Users and permissions (IAM)](day-02-iam-deep-dive/README.md) | Rules that control who can do what |
| 3 | [Virtual servers (EC2)](day-03-ec2-fundamentals/README.md) | Your first web server |
| 4 | [Disks and backups (EBS, AMIs)](day-04-ebs-amis-and-patching/README.md) | A server backup you can restore |
| 5 | [Private networks (VPC)](day-05-vpc-from-scratch/README.md) | Your own network in the cloud |
| 6 | [Network security](day-06-vpc-security/README.md) | Firewalls for a three-tier app |
| 7 | [Domain names (Route 53)](day-07-route53-dns/README.md) | Friendly names for your servers |

### Week 2: Storage, automation and code

| Day | You learn | You build |
| --- | --- | --- |
| 8 | [File storage (S3)](day-08-s3-storage-and-security/README.md) | A safe, private storage bucket |
| 9 | [Websites with S3 and CloudFront](day-09-static-site-s3-cloudfront/README.md) | A fast HTTPS website |
| 10 | [Command line and Python (CLI, Boto3)](day-10-aws-cli-and-boto3/README.md) | Scripts that list and control resources |
| 11 | [Infrastructure as code (CloudFormation)](day-11-cloudformation/README.md) | A server created from a file |
| 12 | [Infrastructure as code (Terraform)](day-12-terraform-on-aws/README.md) | The same idea with the most popular tool |
| 13 | [GitHub and AWS together](day-13-github-and-oidc/README.md) | GitHub that talks to AWS without passwords |
| 14 | [Automatic testing (CodeBuild)](day-14-codebuild/README.md) | Tests that run on every change |

### Week 3: Deploying and watching your apps

| Day | You learn | You build |
| --- | --- | --- |
| 15 | [Automatic deployment (CodeDeploy)](day-15-codedeploy/README.md) | Releases that undo themselves if they break |
| 16 | [Release pipelines (CodePipeline)](day-16-codepipeline/README.md) | Push code, and it goes live |
| 17 | [GitHub Actions with Terraform](day-17-github-actions-terraform/README.md) | Reviewed, approved infrastructure changes |
| 18 | [Monitoring (CloudWatch)](day-18-cloudwatch/README.md) | Graphs and email alerts |
| 19 | [Audit logs (CloudTrail, Config)](day-19-cloudtrail-and-config/README.md) | A record of who changed what |
| 20 | [Load balancing and auto scaling](day-20-alb-and-auto-scaling/README.md) | A website that heals and grows by itself |
| 21 | [Databases (RDS)](day-21-rds/README.md) | A private PostgreSQL database |

### Week 4: Modern apps

| Day | You learn | You build |
| --- | --- | --- |
| 22 | [NoSQL databases (DynamoDB)](day-22-dynamodb/README.md) | A fast orders table |
| 23 | [Serverless (Lambda, API Gateway)](day-23-lambda-api-gateway-sam/README.md) | An API with no servers to manage |
| 24 | [Queues and events (SQS, SNS, EventBridge)](day-24-sqs-sns-eventbridge/README.md) | An order system that handles failures |
| 25 | [Containers (Docker, ECR)](day-25-docker-and-ecr/README.md) | Your app packaged as a container |
| 26 | [Running containers (ECS)](day-26-ecs-fargate/README.md) | Containers behind a load balancer |
| 27 | [Kubernetes (EKS)](day-27-eks/README.md) | Your app on Kubernetes |
| 28 | [Passwords and encryption (Secrets Manager, KMS)](day-28-secrets-and-kms/README.md) | Safe storage for secrets |

### Week 5: Put it all together

| Day | You learn | You build |
| --- | --- | --- |
| 29 | [Saving money and staying secure](day-29-cost-well-architected-guardduty/README.md) | Budget alerts and threat detection |
| 30 | [Final project and interview prep](day-30-capstone-and-interview-prep/README.md) | A complete app for your portfolio |

## Get started in 3 steps

1. Read [PREREQUISITES.md](PREREQUISITES.md) and install the tools.
2. Read [COST-AND-CLEANUP.md](COST-AND-CLEANUP.md) so you never get a surprise bill.
3. Open [Day 1](day-01-devops-and-aws-account-setup/README.md) and start.

Or download the course to your computer:

```bash
git clone https://github.com/ckgiri/aws-devops-zero-to-hero.git
cd aws-devops-zero-to-hero
```

## Short on time?

You do not have to do all 30 days in order. Pick a shorter path:

| If you want to | Do these days |
| --- | --- |
| Learn the AWS basics | 1 to 9 |
| Learn CI/CD and deployments | 1, 2, 12 to 17 |
| Learn containers and Kubernetes | 1, 2, 5, 20, 25 to 27 |
| Learn serverless | 1, 2, 22 to 24 |
| Prepare for an interview next week | Day 30, then the interview questions of each day |

## Why learn with this course?

- **Safe from day one.** You learn the secure way first, the way real companies work, so you never build bad habits.
- **Real hands-on work.** Every day ends with something running that you built yourself.
- **No surprise bills.** Every lesson tells you the cost first and gives you a cleanup script.
- **Up to date.** Uses current AWS services and tools, not methods from old tutorials.
- **Job focused.** Over 200 interview questions with answers, troubleshooting scenarios and resume tips.

## FAQ

<details>
<summary>Is it really free?</summary>

Yes. All lessons and code are free under the MIT license. You only pay AWS for what you use, about $5 for the whole course if you clean up every day.

</details>

<details>
<summary>I have never used AWS. Can I do this?</summary>

Yes. Day 1 starts from zero, and every new word is explained when it first appears. Basic terminal skills are enough.

</details>

<details>
<summary>How long does each day take?</summary>

About 1 hour for most days, up to 2 hours for bigger topics. Each lesson shows its time at the top.

</details>

<details>
<summary>Do I need to do the days in order?</summary>

It is best for beginners, because later days build on earlier ones. If you already know some AWS, use the shorter paths above.

</details>

<details>
<summary>Will this help me pass AWS certifications?</summary>

It helps a lot with the hands-on parts of Cloud Practitioner, Solutions Architect Associate and DevOps Engineer exams. Use practice tests as well.

</details>

<details>
<summary>I am stuck. Where can I get help?</summary>

Every lesson has a Troubleshooting table. If that does not help, ask in [Discussions](https://github.com/ckgiri/aws-devops-zero-to-hero/discussions).

</details>

## Help others find this course

If this course helps you:

- ⭐ Star this repository.
- Share it with a friend who is learning cloud.
- Found a mistake? Open an issue or a pull request. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE) © C.K. Giri
