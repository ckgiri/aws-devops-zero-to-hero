# Day 14: Continuous Integration With AWS CodeBuild

| Time | Cost | You need |
| --- | --- | --- |
| 75 minutes | Free tier: 100 build minutes a month on `BUILD_GENERAL1_SMALL` | Day 13 GitHub repository, AWS CLI |

## What you will build

A CodeBuild project, `aws30-build`, that pulls your GitHub repository, installs dependencies, runs unit tests with pytest, publishes a test report and stores a zipped artifact in S3.

```mermaid
flowchart LR
    GH[GitHub repository] --> CB[CodeBuild aws30-build]
    CB -->|buildspec.yml| C[Container: Amazon Linux 2023, Python 3.12]
    C --> T[pytest JUnit report]
    C --> A[S3 aws30-artifacts-ACCOUNT]
    C --> L[CloudWatch Logs]
```

## Why it matters

Continuous integration means every change is built and tested the same way on a clean machine. CodeBuild gives you that machine per build, with no Jenkins server to patch. You pay per build minute, and it plugs straight into CodePipeline on Day 16.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Project | Settings: source, build image, compute size, service role, artifact location |
| `buildspec.yml` | The build recipe that lives in your repository |
| Phases | `install`, `pre_build`, `build`, `post_build`, run in order |
| Artifacts | Files saved after the build, here a ZIP in S3 |
| Reports | Test results (JUnit) shown as pass and fail counts in the console |
| Service role | IAM role CodeBuild assumes; it needs logs, S3 and report permissions |

## The buildspec

[buildspec.yml](buildspec.yml) installs [app/requirements.txt](app/requirements.txt), runs the tests in [app/test_app.py](app/test_app.py) and saves `app.py` as the artifact. A failing command in `build` fails the whole build, which is what stops broken code.

Run the same tests locally first:

```bash
cd day-14-codebuild/app
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
python -m pytest -q
```

## Lab

### Step 1: Connect GitHub

CodeBuild console, **Create project**, source provider GitHub, **Connect using OAuth** or a GitHub App connection. Do this once per account and Region, then cancel the wizard. The script below reuses the connection.

### Step 2: Create the project

```bash
GITHUB_URL=https://github.com/<you>/aws-zero-to-hero-30-days-devops-journey.git \
  ./day-14-codebuild/scripts/create-project.sh
```

[scripts/create-project.sh](scripts/create-project.sh) creates the artifact bucket, a least-privilege service role and the project.

### Step 3: Start a build

```bash
BUILD_ID=$(aws codebuild start-build --project-name aws30-build --query 'build.id' --output text)
aws codebuild batch-get-builds --ids "$BUILD_ID" \
  --query 'builds[0].{status:buildStatus,phase:currentPhase}'
```

Repeat the second command until the status is `SUCCEEDED`.

### Step 4: Break it on purpose

Change `"ok"` to `"down"` in `app.py`, push, and start another build. The `BUILD` phase fails, the report shows one failed test, and no artifact is written.

## Verify

```bash
aws s3 ls "s3://aws30-artifacts-$(aws sts get-caller-identity --query Account --output text)/"
```

Expected: an `aws30-build` object. The console's **Reports** tab shows 2 passed tests.

## Cleanup

Keep the project if you continue to Day 16. Otherwise:

```bash
./day-14-codebuild/scripts/cleanup.sh               # KEEP_BUCKET=1 keeps artifacts for Day 15
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `YAML_FILE_ERROR` | Check indentation and the `buildspec` path in the project source |
| `AccessDenied` on S3 upload | The bucket name in the role policy does not match the artifact bucket |
| `CLIENT_ERROR: authentication required` | Connect GitHub in the console (Step 1) |
| Build waits in `QUEUED` | New accounts have low concurrent build limits; wait or request an increase |
| `pip install` slow every build | Enable local or S3 cache; this buildspec caches the pip directory |

## Production notes

- Keep secrets out of buildspec files. Use `env: parameter-store:` or `secrets-manager:` (Day 28).
- Pin the build image version and dependency versions so builds repeat.
- Use a webhook with filter groups so pull requests build automatically.
- GitHub Actions (Day 17) can replace CodeBuild for many teams. CodeBuild stays useful when builds need VPC access or AWS-hosted runners.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Build specification reference](https://docs.aws.amazon.com/codebuild/latest/userguide/build-spec-ref.html)
- [CodeBuild test reports](https://docs.aws.amazon.com/codebuild/latest/userguide/test-reporting.html)
- [CodeBuild pricing](https://aws.amazon.com/codebuild/pricing/)

Previous: [Day 13](../day-13-github-and-oidc/README.md) · Next: [Day 15: CodeDeploy](../day-15-codedeploy/README.md)
