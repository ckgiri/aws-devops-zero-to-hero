# Day 15: Deployments With AWS CodeDeploy

## Overview

Building software is half the job; installing it on servers safely is the other half. AWS CodeDeploy copies your app to servers, runs your install steps and checks that the app is healthy. Today you deploy to an EC2 instance, update it and watch an automatic rollback. By the end deployments are repeatable, recorded and reversible.

Copying files over SSH does not scale and leaves no history. CodeDeploy records every deployment, runs the same hooks on every server, deploys in batches and rolls back on failure. The same model works for Lambda and ECS blue/green deployments.

## How it works

### From build to running app

CodeBuild produced a tested package. Now it needs to get onto servers, replace the old version and start, without someone typing commands on each machine. That is the job of a deployment tool.

### The parts of CodeDeploy

| Part | What it is | In this lab |
| --- | --- | --- |
| Agent | A small program on each server that receives instructions | Installed by user data |
| Application | A name grouping deployments | `aws30-app` |
| Deployment group | Which servers, which strategy, rollback rules | Instances tagged `Name=aws30-deploy` |
| Revision | A ZIP in S3 with your code and `appspec.yml` | `bundle-<time>.zip` |
| Deployment configuration | How many servers at a time | `AllAtOnce` |

### The appspec, explained

```yaml
version: 0.0
os: linux
files:
  - source: /app.py
    destination: /opt/aws30-app        # copy app.py here
hooks:
  BeforeInstall:
    - location: scripts/before_install.sh    # install Python, create user
  AfterInstall:
    - location: scripts/after_install.sh     # build virtualenv
  ApplicationStart:
    - location: scripts/start.sh             # restart the service
  ValidateService:
    - location: scripts/validate.sh          # curl /health, fail if not OK
```

The agent runs the hooks in order. Each script must exit with code 0. Any other code fails the deployment.

### Why ValidateService matters most

Copying files and starting a service can "succeed" even when the app crashes a second later. `ValidateService` checks that the app really answers. In this lab it calls `/health` for up to 60 seconds. If it never gets a good answer, the deployment fails and **automatic rollback** redeploys the last good revision.

### Deployment strategies

| Strategy | How it works | Trade-off |
| --- | --- | --- |
| All at once | Update every server together | Fastest; brief outage if it breaks |
| Half at a time | Update 50%, then the rest | Half capacity during the update |
| One at a time | Update servers one by one | Slowest; safest |
| Blue/green | New servers get the new version, traffic switches | Extra servers for a while; instant switch back |

With a load balancer (Day 20), CodeDeploy removes each server from traffic while updating it.

### Try it: read the agent's log

After your first deployment in the lab, open a Session Manager shell on the instance:

```bash
sudo tail -n 30 /var/log/aws/codedeploy-agent/codedeploy-agent.log
ls /opt/codedeploy-agent/deployment-root/
```

The log shows each hook starting and finishing. When a deployment fails, the console says "ScriptFailed", and this log shows which script and its output. Also check the scripts' own output:

```bash
sudo cat /opt/codedeploy-agent/deployment-root/deployment-logs/codedeploy-agent-deployments.log | tail -20
```

### Key terms

| Term | Plain meaning |
| --- | --- |
| Application | Name that groups deployments, with a compute platform: Server, Lambda or ECS |
| Deployment group | The target servers (by tag or Auto Scaling group) plus the strategy and rollback rules |
| Revision | A versioned bundle in S3 or GitHub containing `appspec.yml` |
| `appspec.yml` | Which files go where and which scripts run at each lifecycle hook |
| Deployment config | How many hosts at a time: `AllAtOnce`, `HalfAtATime`, `OneAtATime` |
| In-place and blue/green | Update existing servers, or start new servers and switch traffic |

### Common beginner mistakes

- The agent is not installed or not running, so deployments wait forever.
- Instance tags do not match the deployment group filter.
- Scripts without `#!/usr/bin/env bash` at the top, or not executable.
- No `ValidateService` hook, so broken releases are reported as successful.

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | About $0.01 per hour for one t3.micro (free tier eligible); CodeDeploy to EC2 is free | Day 14 artifact bucket |

## What you will build

A CodeDeploy application, `aws30-app`, that installs a Python web app on a tagged EC2 instance, runs it under systemd and checks its health. A failed health check rolls the deployment back automatically.

```mermaid
flowchart LR
    B[bundle/ with appspec.yml] -->|aws deploy push| S3[(S3 aws30-artifacts)]
    S3 --> CD[CodeDeploy aws30-dg]
    CD --> AG[CodeDeploy agent on EC2 tag Name=aws30-deploy]
    AG --> H1[BeforeInstall] --> H2[AfterInstall] --> H3[ApplicationStart] --> H4[ValidateService]
    H4 -->|fails| RB[Automatic rollback]
```

## The bundle

| File | Purpose |
| --- | --- |
| [bundle/appspec.yml](bundle/appspec.yml) | File copies and four hooks |
| [bundle/app.py](bundle/app.py) | Flask app with `/health` that reports a version |
| [bundle/aws30-app.service](bundle/aws30-app.service) | systemd unit running gunicorn on port 80 as user `aws30` |
| [bundle/scripts/](bundle/scripts/) | Install Python, build a virtualenv, start the service, check health |

## Lab

### Step 1: Infrastructure

```bash
./day-15-codedeploy/scripts/setup.sh
```

[scripts/setup.sh](scripts/setup.sh) creates an instance role (Session Manager, read artifacts), a CodeDeploy service role, one t3.micro with IMDSv2 and the CodeDeploy agent, the application and deployment group `aws30-dg` with auto rollback. Wait 3 minutes for the agent to install.

Check the agent through Session Manager:

```bash
aws ssm start-session --target <instance-id>
sudo systemctl status codedeploy-agent
```

### Step 2: Deploy v1

The bucket from Day 14 must exist. Create it with `aws s3 mb s3://aws30-artifacts-<account-id>` if you skipped that day.

```bash
DEPLOYMENT=$(./day-15-codedeploy/scripts/deploy.sh)
aws deploy wait deployment-successful --deployment-id "$DEPLOYMENT"
```

### Step 3: Deploy v2

Change `APP_VERSION=v1` to `v2` in `aws30-app.service`, then run Step 2 again. On the instance, `curl -s localhost/health` returns `"version":"v2"`.

### Step 4: Watch a rollback

In `validate.sh`, change `/health` to `/missing` and deploy. `ValidateService` fails after 60 seconds. CodeDeploy marks the deployment failed and redeploys the last good revision. Undo the change afterwards.

## Verify

```bash
aws deploy list-deployments --application-name aws30-app --deployment-group-name aws30-dg \
  --query 'deployments' --output table
aws deploy get-deployment --deployment-id "$DEPLOYMENT" \
  --query 'deploymentInfo.{status:status,rollback:rollbackInfo}'
```

Expected: two `Succeeded` deployments, one `Failed`, and one rollback deployment.

## Cleanup

```bash
./day-15-codedeploy/scripts/cleanup.sh
./day-14-codebuild/scripts/cleanup.sh   # removes the artifact bucket
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Deployment stays `InProgress`, no hosts | Agent not running, or the instance tag does not match `Name=aws30-deploy` |
| `HEALTH_CONSTRAINTS` | Hook failed; read `/var/log/aws/codedeploy-agent/codedeploy-agent.log` on the instance |
| `ScriptFailed` in `AfterInstall` | pip could not reach the internet; the instance needs a public subnet or NAT |
| `The overall deployment failed because too many individual instances failed` | Expected with one host; read the per-host events in the console |
| `AccessDenied` downloading the bundle | Instance role lacks `s3:GetObject` on the artifact bucket |

## Production notes

- Deploy to an Auto Scaling group behind a load balancer (Day 20), so CodeDeploy takes hosts out of the target group during the update.
- Use `OneAtATime` or a percentage config for in-place updates, or blue/green for no capacity loss.
- Add CloudWatch alarms (Day 18) to the deployment group so a rising error rate also triggers rollback.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [AppSpec file reference](https://docs.aws.amazon.com/codedeploy/latest/userguide/reference-appspec-file.html)
- [Lifecycle event hooks for EC2](https://docs.aws.amazon.com/codedeploy/latest/userguide/reference-appspec-file-structure-hooks.html)
- [Redeploy and roll back](https://docs.aws.amazon.com/codedeploy/latest/userguide/deployments-rollback-and-redeploy.html)

Previous: [Day 14](../day-14-codebuild/README.md) · Next: [Day 16: CodePipeline](../day-16-codepipeline/README.md)
