# AWS Zero to Hero: 30 Days DevOps Journey

A hands-on, 30-day path from an empty AWS account to running CI/CD pipelines. Each day has a lesson, working lab code, a cleanup script and interview questions.

> **Status:** Days 1 to 15 are published. Days 16 to 30 are coming soon.

## What makes this course different

| Topic | Many older courses | This course |
| --- | --- | --- |
| Sign-in | Root user or IAM user access keys | IAM Identity Center with short-lived credentials |
| CI/CD to AWS | Access keys stored in CI secrets | GitHub OIDC roles limited to one repository and branch |
| Source control | AWS CodeCommit | GitHub with branch protection |
| EC2 access | SSH keys and port 22 | Session Manager and IMDSv2 |
| CloudFront and S3 | Origin Access Identity, public buckets | Origin Access Control, private buckets |
| Terraform state | DynamoDB lock table | S3 native locking (`use_lockfile`) |
| Every lab | Ends at "it works" | Verify step, cleanup script and cost table |

## Days

| Day | Topic | You build |
| --- | --- | --- |
| 1 | [DevOps and AWS account setup](day-01-devops-and-aws-account-setup/README.md) | Secure account, budget alarm, CLI with SSO |
| 2 | [IAM deep dive](day-02-iam-deep-dive/README.md) | Least-privilege policies, admin-policy finder |
| 3 | [EC2 fundamentals](day-03-ec2-fundamentals/README.md) | Web server with user data and Session Manager |
| 4 | [EBS, AMIs and patching](day-04-ebs-amis-and-patching/README.md) | Data volume, snapshot, golden AMI |
| 5 | [VPC from scratch](day-05-vpc-from-scratch/README.md) | Public and private subnets, routing, optional NAT |
| 6 | [VPC security](day-06-vpc-security/README.md) | Security groups, NACLs, flow logs |
| 7 | [Route 53 DNS](day-07-route53-dns/README.md) | Private hosted zone, records, weighted release |
| 8 | [S3 storage and security](day-08-s3-storage-and-security/README.md) | Encrypted versioned bucket with lifecycle rules |
| 9 | [Static site with S3 and CloudFront](day-09-static-site-s3-cloudfront/README.md) | HTTPS site with OAC |
| 10 | [AWS CLI and Boto3](day-10-aws-cli-and-boto3/README.md) | JMESPath queries, inventory script |
| 11 | [CloudFormation](day-11-cloudformation/README.md) | Web server stack with change sets |
| 12 | [Terraform on AWS](day-12-terraform-on-aws/README.md) | Remote state and a reusable stack |
| 13 | [GitHub and OIDC](day-13-github-and-oidc/README.md) | Keyless GitHub Actions access to AWS |
| 14 | [CodeBuild](day-14-codebuild/README.md) | CI build with tests and reports |
| 15 | [CodeDeploy](day-15-codedeploy/README.md) | EC2 deployment with automatic rollback |
| 16 to 30 | CodePipeline, CloudWatch, containers, EKS, serverless, capstone | Coming soon |

## How each day is laid out

```text
day-NN-topic/
├── README.md       lesson: cost, diagram, concepts, lab, verify, cleanup, troubleshooting
├── scripts/        lab and cleanup scripts
├── ...             templates, policies, Terraform or app code
└── interview.md    questions with answers
```

## Start here

1. Read [PREREQUISITES.md](PREREQUISITES.md).
2. Read [COST-AND-CLEANUP.md](COST-AND-CLEANUP.md) and set a budget alarm on Day 1.
3. Work through one day at a time. Run the cleanup step before you stop.

## Contributing

Fixes and improvements are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). Report security issues as described in [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE)
