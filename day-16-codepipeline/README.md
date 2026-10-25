# Day 16: A Full CI/CD Pipeline With AWS CodePipeline

## Overview

A pipeline connects all the steps from a code change to a running release. AWS CodePipeline watches your repository and moves each change through build, approval and deploy. Today you build a four-stage pipeline as one CloudFormation stack. By the end a `git push` releases your app, with a human check before production.

Days 14 and 15 worked, but you had to start each step by hand. A pipeline links them: every change goes through the same tests and the same deployment, and the console shows which commit is in which stage. The approval gate is how many teams control releases to production.

## How it works

### Why connect the steps

On Day 14 you started a build by hand. On Day 15 you started a deployment by hand. In a real team, someone forgets a step, deploys the wrong build, or skips tests "just this once". A pipeline removes the human steps: every change takes the same path, in the same order.

### How a change moves through the pipeline

```text
git push to main
  → Source stage    downloads the commit, saves it as artifact SourceOutput
  → Build stage     CodeBuild tests it and packages BuildOutput
  → Approve stage   waits for a person to click Approve
  → Deploy stage    CodeDeploy installs BuildOutput on the servers
```

Each stage starts only when the one before it succeeded. A failed test in Build stops the change, so nothing broken reaches the servers.

### Artifacts: what moves between stages

Stages do not share a disk. Each action saves its output as a ZIP in the pipeline's S3 **artifact bucket**, and the next action names that artifact as its input. In the template:

```yaml
- Name: TestAndPackage
  InputArtifacts:  [{ Name: SourceOutput }]
  OutputArtifacts: [{ Name: BuildOutput }]
```

If a stage cannot find its input, check that the names match exactly.

### Connecting to GitHub safely

CodePipeline reaches GitHub through a **connection** (AWS CodeConnections). You approve it once in the browser by installing the AWS Connector app on your repository. After that, no personal access token is stored anywhere. A new connection starts as `PENDING` and must be `AVAILABLE` before the pipeline can use it.

### Approvals and execution modes

A **manual approval** pauses the pipeline. The approver can look at test reports and logs, then approve or reject with a comment. Approvals time out after 7 days.

When several changes arrive close together, the **execution mode** decides what happens:

| Mode | Behavior | Good for |
| --- | --- | --- |
| Superseded | A newer change can replace an older one waiting at a stage | Fast-moving apps that always want the latest |
| Queued | Changes run one by one, in order | Releases where every change must go out |
| Parallel | Each change runs independently | Feature branches and test environments |

### Try it: follow a run from the CLI

After the lab creates the pipeline, push a small change and watch it:

```bash
aws codepipeline get-pipeline-state --name aws30-pipeline \
  --query 'stageStates[].[stageName,latestExecution.status]' --output table
```

Example while waiting for approval:

```text
-----------------------------------
|        GetPipelineState         |
+-----------+---------------------+
|  Source   |  Succeeded          |
|  Build    |  Succeeded          |
|  Approve  |  InProgress         |
|  Deploy   |  None               |
+-----------+---------------------+
```

List recent runs and which commit each one carried:

```bash
aws codepipeline list-pipeline-executions --pipeline-name aws30-pipeline --max-items 5 \
  --query 'pipelineExecutionSummaries[].[status,sourceRevisions[0].revisionId,startTime]' --output table
```

### Key terms

| Term | Plain meaning |
| --- | --- |
| Stage | A column in the pipeline: Source, Build, Approve, Deploy |
| Action | A task in a stage, run by a provider such as CodeBuild or CodeDeploy |
| Artifact | Files passed between stages, stored in the pipeline's S3 bucket |
| Connection | CodeConnections (formerly CodeStar Connections) link to GitHub without tokens |
| Pipeline type V2 | Git triggers with branch and file filters, variables, per-minute pricing |
| Execution mode | `QUEUED` runs one change at a time in order; `SUPERSEDED` skips older ones |

### Common beginner mistakes

- Leaving the connection in `PENDING`; the Source stage fails until it is approved.
- Artifact names that do not match between stages.
- Pipeline role missing `codebuild:StartBuild` or CodeDeploy permissions.
- Treating the approval as a rubber stamp. Look at the build report before approving.

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | V2 pipelines: first 100 action minutes a month free, then $0.002 per minute; CodeBuild free tier; one t3.micro from Day 15 | Days 14 and 15 |

## What you will build

A pipeline, `aws30-pipeline`, that starts on every push to `main`, runs the tests, waits for a human approval and deploys to EC2 with CodeDeploy. The whole pipeline is one CloudFormation stack.

```mermaid
flowchart LR
    P[git push main] --> S[Source: GitHub via CodeConnections]
    S --> B[Build: CodeBuild tests + package]
    B --> A{Manual approval}
    A -->|Approve| D[Deploy: CodeDeploy aws30-dg]
    A -->|Reject| X[Stop]
    D --> E[EC2 aws30-deploy]
```

## Lab

### Step 1: Prerequisites

The Day 15 application `aws30-app`, deployment group `aws30-dg` and the EC2 instance must exist. Run `day-15-codedeploy/scripts/setup.sh` again if you cleaned up.

### Step 2: Connect GitHub

Console: **Developer Tools, Settings, Connections, Create connection**, provider GitHub, name `aws30-github`. Install the AWS Connector app on your fork. The status must be **Available**. Copy the ARN.

### Step 3: Deploy the pipeline stack

```bash
CONNECTION_ARN=arn:aws:codeconnections:us-east-1:111122223333:connection/abc \
REPO=<you>/aws-devops-zero-to-hero \
APPROVAL_EMAIL=you@example.com \
  ./day-16-codepipeline/scripts/deploy.sh
```

[templates/pipeline.yaml](templates/pipeline.yaml) creates the artifact bucket (30-day expiry), least-privilege roles, the build project using [buildspec.yml](buildspec.yml) and the four-stage pipeline. Confirm the SNS email subscription if you gave an address.

### Step 4: Release a change

Edit the greeting in `day-15-codedeploy/bundle/app.py`, commit and push to `main`. Watch the pipeline:

```bash
aws codepipeline get-pipeline-state --name aws30-pipeline \
  --query 'stageStates[].{stage:stageName,status:latestExecution.status}' --output table
```

When it reaches **Approve**, open the console, check the build logs and approve.

### Step 5: Stop a bad change

Break a test in `day-14-codebuild/app/test_app.py` and push. The Build stage fails, so nothing reaches EC2. Revert the change.

## Verify

On the instance (Session Manager):

```bash
curl -s localhost/health
```

Expected: `"version"` shows the first 7 characters of your commit ID, written by the buildspec.

## Cleanup

```bash
./day-16-codepipeline/scripts/cleanup.sh
./day-15-codedeploy/scripts/cleanup.sh
```

Delete the GitHub connection in the console when you finish the course.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Source fails with `Unable to use Connection` | Connection is `PENDING`; finish the handshake, or the role lacks `UseConnection` |
| Pipeline does not start on push | Branch name differs, or the AWS Connector app cannot see the repository |
| Build `COMMAND_EXECUTION_ERROR` | Read the CodeBuild log; usually a failing test |
| Deploy fails with `ApplicationDoesNotExistException` | Day 15 resources missing or in another Region |
| Approval email never arrives | Confirm the SNS subscription email |

## Production notes

- Deploy to a staging environment first, run tests against it, then approve production.
- Keep the pipeline itself in code (this template or Terraform) and change it through pull requests.
- Use separate AWS accounts for tooling, staging and production, with cross-account deploy roles.
- For containers, swap the Deploy action for ECS (Day 26) or use GitHub Actions (Day 17).

## Interview questions

See [interview.md](interview.md).

## Further reading

- [CodePipeline pipeline types](https://docs.aws.amazon.com/codepipeline/latest/userguide/pipeline-types.html)
- [GitHub connections](https://docs.aws.amazon.com/codepipeline/latest/userguide/connections-github.html)
- [CodePipeline pricing](https://aws.amazon.com/codepipeline/pricing/)

Previous: [Day 15](../day-15-codedeploy/README.md) · Next: [Day 17: GitHub Actions CI/CD with Terraform](../day-17-github-actions-terraform/README.md)
