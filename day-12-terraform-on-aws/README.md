# Day 12: Terraform on AWS

| Time | Cost | You need |
| --- | --- | --- |
| 2 to 3 hours | One `t3.micro` and a tiny state bucket: free tier or a few cents. No NAT gateway. | Days 5 and 11, Terraform 1.10+ |

## What you will build

1. A **bootstrap** stack: an encrypted, versioned, private S3 bucket for Terraform state.
2. An **infra** stack, stored in that bucket with S3 native locking: a two-zone VPC, public and private subnets, a security group, an IAM role and an IMDSv2 web server reachable through Session Manager.

```mermaid
flowchart LR
    DEV[terraform plan / apply] -->|reads and writes state, takes lock| S3[(aws30-tfstate-account bucket<br/>versioned, encrypted)]
    DEV -->|AWS API| AWS[VPC, subnets, IGW, routes,<br/>security group, role, EC2]
```

Both configurations pass `terraform fmt -check` and `terraform validate` with Terraform 1.14 and AWS provider 6.x.

## Why it matters

Terraform is the most common IaC tool in job descriptions. Compared with Day 11, the big new idea is **state**: Terraform keeps a file mapping your code to real resource IDs. Where and how you store that file decides whether a team can work safely together.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Provider | Plugin that talks to an API, here `hashicorp/aws` |
| Resource | Something Terraform creates and manages |
| Data source | Something Terraform only reads, like the latest AMI |
| State | Terraform's record of what it manages, with real IDs |
| Backend | Where state is stored. `s3` for teams. |
| Locking | Stops two people applying at once. S3 native locking (`use_lockfile`) needs Terraform 1.10+. |
| Plan | The diff between code and reality |
| `default_tags` | Provider-level tags added to every resource |

## Lab

```bash
export AWS_PROFILE=aws30
cd day-12-terraform-on-aws
```

### Step 1: Bootstrap the state bucket

```bash
cd bootstrap
terraform init
terraform apply          # type yes after reading the plan
terraform output -raw state_bucket
cd ..
```

This small stack uses local state. That is normal for a bootstrap: the bucket must exist before anything can store state in it. Keep `bootstrap/terraform.tfstate` safe, or import the bucket later.

### Step 2: Point the infra stack at the bucket

```bash
cd infra
cp backend.tf.example backend.tf
# edit backend.tf: replace <account-id> with your account ID
cp terraform.tfvars.example terraform.tfvars
terraform init
```

### Step 3: Plan, read, apply

```bash
terraform plan -out=tfplan
terraform apply tfplan
terraform output website_url
```

Reading the plan is the most important habit. `+` creates, `~` changes in place, `-/+` **destroys and recreates**. A `-/+` on a database in production is an incident.

### Step 4: Change something

Set `instance_type = "t3.small"` in `terraform.tfvars` and plan again: `~ update in-place`. Then change the user data text in `main.tf` and plan: `-/+ must be replaced`, because `user_data_replace_on_change = true`.

### Step 5: Look at the state, safely

```bash
terraform state list
terraform state show aws_instance.web | head -20
aws s3 ls s3://aws30-tfstate-<account-id>/day-12/
```

Never edit state by hand. Use `terraform state mv`, `terraform import` blocks and `removed` blocks.

## Verify

```text
website_url = "http://ec2-13-233-0-1.ap-south-1.compute.amazonaws.com"
```

`curl` on that URL returns `<h1>Deployed by Terraform: aws30-dev</h1>` after the instance finishes booting. Every resource in the console has the tags `project`, `environment` and `managed_by`.

## Cleanup

```bash
cd infra && terraform destroy
```

Keep the bootstrap bucket if you continue to Days 13 to 17, which reuse it. At the end of the course:

```bash
cd ../bootstrap
bash ../../day-08-s3-storage-and-security/cleanup.sh aws30-tfstate-<account-id>   # empties all versions
terraform destroy
```

## Troubleshooting

| Problem | Fix |
| --- | --- |
| `Error acquiring the state lock` | Someone else (or a crashed run) holds it. Wait, or `terraform force-unlock <id>` only if you are sure. |
| `Backend configuration changed` | `terraform init -reconfigure` |
| `UnauthorizedOperation` | SSO token expired: `aws sso login` |
| Plan wants to replace everything after renaming a resource | Add a `moved` block from the old address to the new one |

## Production notes

- One state per environment and per component (network, data, apps) keeps the blast radius small.
- Run `plan` in CI on every pull request and `apply` only from the main branch (Day 17).
- Pin provider versions and commit `.terraform.lock.hcl` in real projects. It is ignored here only to keep the course repository small.
- Use well-maintained community modules (for example `terraform-aws-modules/vpc/aws`) for production networks, after reading what they create.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Terraform AWS provider documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [S3 backend and state locking](https://developer.hashicorp.com/terraform/language/backend/s3)
- [Refactoring with moved blocks](https://developer.hashicorp.com/terraform/language/modules/develop/refactoring)

Previous: [Day 11](../day-11-cloudformation/README.md) · Next: [Day 13: GitHub and OIDC](../day-13-github-and-oidc/README.md)
