# Day 17: GitHub Actions CI/CD for Terraform With OIDC

## Overview

Many teams run CI/CD in GitHub Actions instead of AWS developer tools. Today you run Terraform from GitHub Actions: a plan on every pull request, and apply after a reviewer approves. Two IAM roles keep the plan read-only and the apply narrow. By the end, every infrastructure change is visible, reviewed and applied by CI only.

Running `terraform apply` from a laptop works for one person. In a team it means unknown versions, unreviewed changes and shared admin keys. Running Terraform in CI makes every change visible in a pull request, reviewed, and applied by a role that only CI can assume.

## How it works

### The idea in one sentence

Pull requests show a Terraform plan, and merges apply it after a human approves. Nobody runs `terraform apply` from a laptop.

### GitHub Actions basics

A **workflow** is a YAML file in `.github/workflows/`. A minimal one:

```yaml
name: hello
on: [push]                     # when to run
jobs:
  say-hello:                   # one job
    runs-on: ubuntu-latest     # a fresh virtual machine
    steps:
      - uses: actions/checkout@v4      # a ready-made action
      - run: echo "Commit $GITHUB_SHA" # a shell command
```

| Word | Meaning |
| --- | --- |
| Event | What starts the workflow: `push`, `pull_request`, a schedule |
| Job | A group of steps on one runner; jobs run in parallel unless `needs:` links them |
| Step | One action or shell command |
| Action | A reusable step, such as `hashicorp/setup-terraform` |
| Runner | The machine that runs a job |
| Variables and secrets | Settings stored in the repository; secrets are hidden in logs |

### The flow this lesson builds

```text
Pull request opened
  → job plan (role aws30-tf-plan, read-only)
      terraform fmt -check, init, validate, plan
      plan posted as a PR comment

Merged to main
  → job plan again
  → job apply  (environment: production)
      waits for a reviewer → role aws30-tf-apply → terraform apply
```

### Why two roles

A pull request can come from any branch, and its workflow file could be edited by whoever opened it. So the plan role is **read-only**: even a malicious change cannot create or delete anything.

The apply role can change resources, but its trust policy accepts only this `sub`:

```text
repo:<owner>/<repo>:environment:production
```

GitHub puts that value in the token only when a job uses the `production` environment, and the environment requires an approval and allows only `main`. So the only path to the apply role goes through a reviewed merge and a human approval.

### Reading a plan comment

```text
Terraform will perform the following actions:

  # aws_s3_bucket.reports will be created
  + resource "aws_s3_bucket" "reports" {
      + bucket = "aws30-gha-production-111122223333"
    }

Plan: 1 to add, 0 to change, 0 to destroy.
```

Reviewers check two things: is this what the pull request claims to do, and is anything being destroyed or replaced that should not be?

### Try it: a safe first workflow

Before the Terraform workflow, check that OIDC works with a read-only call. Create `.github/workflows/whoami.yml`:

```yaml
name: whoami
on: workflow_dispatch
permissions:
  id-token: write
  contents: read
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ vars.AWS_PLAN_ROLE_ARN }}
          aws-region: us-east-1
      - run: aws sts get-caller-identity
```

Run it from the **Actions** tab with **Run workflow**. The log should show an ARN ending in `assumed-role/aws30-tf-plan/...`. If this works, the Terraform workflow will authenticate too.

### Key terms

| Term | Plain meaning |
| --- | --- |
| Plan and apply split | Plan is safe to run on any pull request; apply changes real resources |
| GitHub environment | Named target with protection rules such as required reviewers |
| OIDC `sub` for environments | `repo:<owner>/<repo>:environment:production`, used to lock the apply role |
| `concurrency` | Stops two workflows from changing the same state at the same time |
| `-lock=false` on plan | The read-only plan role cannot write the S3 lock file; apply still locks |
| Repository variables | Non-secret settings such as role ARNs, stored in Settings, Variables |

### Common beginner mistakes

- Missing `permissions: id-token: write` at workflow or job level.
- Apply job without `environment: production`, so the role refuses it.
- Plan failing on the state lock: the read-only role cannot write the lock file, so plan uses `-lock=false`.
- Forgetting the `paths` filter, so every commit runs Terraform.

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | Free: GitHub Actions minutes on public repositories, one empty S3 bucket | Day 12 state bucket, Day 13 OIDC provider |

## What you will build

A GitHub Actions workflow that runs `terraform plan` on every pull request and posts the plan as a comment. After merge, `terraform apply` runs only after a reviewer approves the `production` environment. Two IAM roles keep plan read-only and apply narrow.

```mermaid
flowchart TB
    PR[Pull request] --> P[Job plan: role aws30-tf-plan, read-only]
    P --> C[Plan posted as PR comment]
    M[Merge to main] --> P2[Job plan]
    P2 --> G{Environment production: reviewer approves}
    G --> A[Job apply: role aws30-tf-apply]
    A --> S3[(State in S3 with use_lockfile)]
```

## Lab

### Step 1: Create the roles

```bash
cd day-17-github-actions-terraform/iam
terraform init
terraform apply \
  -var="github_repository=<you>/aws-devops-zero-to-hero" \
  -var="state_bucket=aws30-tfstate-<account-id>"
```

[iam/main.tf](iam/main.tf) reads the Day 13 OIDC provider and creates:

- `aws30-tf-plan`: `ReadOnlyAccess` plus state access, trusted from pull requests and `main`.
- `aws30-tf-apply`: may manage only buckets named `aws30-gha-*`, trusted only from the `production` environment.

### Step 2: Configure GitHub

In your fork:

1. Settings, Environments, **New environment** `production`, add yourself as a required reviewer and restrict deployment branches to `main`.
2. Settings, Secrets and variables, Actions, **Variables**: `AWS_PLAN_ROLE_ARN`, `AWS_APPLY_ROLE_ARN`, `TF_STATE_BUCKET`.
3. Copy [workflow-examples/terraform.yml](workflow-examples/terraform.yml) to `.github/workflows/terraform.yml`.

### Step 3: Open a pull request

Change the `Day` tag in [infra/main.tf](infra/main.tf) to `"17a"` on a branch and open a pull request. The plan job comments the plan: one bucket to create.

### Step 4: Merge and approve

Merge the pull request. The workflow waits at **apply** with "Waiting for review". Approve it and watch Terraform create `aws30-gha-production-<account-id>`.

### Step 5: Test the guardrail

Add `resource "aws_sqs_queue" "x" { name = "aws30-test" }` in a pull request. Plan succeeds. After merge and approval, apply fails with `AccessDenied`, because the apply role can only manage `aws30-gha-*` buckets. Revert the change.

## Verify

```bash
aws s3 ls | grep aws30-gha-production
aws s3 ls "s3://aws30-tfstate-<account-id>/day-17/"
```

Expected: the bucket exists, and the state file `terraform.tfstate` is in the state bucket.

## Cleanup

```bash
cd day-17-github-actions-terraform/infra
terraform init -backend-config="bucket=aws30-tfstate-<account-id>" -backend-config="region=us-east-1"
terraform destroy
cd ../iam && terraform destroy -var="github_repository=<you>/aws-devops-zero-to-hero" -var="state_bucket=aws30-tfstate-<account-id>"
```

Delete `.github/workflows/terraform.yml` from your fork so it stops running.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` in apply | The job has no `environment: production`, or the environment name differs |
| Plan fails with `AccessDenied` on the lock file | Keep `-lock=false` for plan, or give the plan role write access to `*.tflock` |
| `Error acquiring the state lock` in apply | A previous run crashed; check for a stale `.tflock` object, then `terraform force-unlock` |
| No comment on the pull request | Workflow lacks `pull-requests: write`, or the PR comes from a fork |
| Workflow never starts | Changed files are outside the `paths` filter |

## Production notes

- Store the plan file as an artifact and apply that exact plan, so reviewers approve what will run.
- Add `tflint`, `checkov` or `trivy config` scans to the plan job.
- One state file and one apply role per environment and account.
- Never give apply roles `AdministratorAccess` by default; grow permissions from errors.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [GitHub: Using environments for deployment](https://docs.github.com/en/actions/managing-workflow-runs-and-deployments/managing-deployments/managing-environments-for-deployment)
- [Terraform S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3)
- [hashicorp/setup-terraform](https://github.com/hashicorp/setup-terraform)

Previous: [Day 16](../day-16-codepipeline/README.md) · Next: [Day 18: CloudWatch](../day-18-cloudwatch/README.md)
