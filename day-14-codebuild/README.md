# Day 14: Continuous Integration With AWS CodeBuild

## Overview

Continuous integration (CI) means every change is built and tested automatically on a clean machine. AWS CodeBuild provides that machine on demand and charges only while it works. Today you write a build recipe that installs dependencies, runs tests and saves the result. By the end a failing test stops a broken change on its own.

CodeBuild gives you that machine per build, with no Jenkins server to patch. You pay per build minute, and it plugs straight into CodePipeline on Day 16.

## How it works

### What continuous integration means

Every time someone pushes code, CI builds it and runs the tests on a clean machine. If anything fails, the team knows within minutes, while the change is still fresh in mind. Problems are caught before they reach users, and "it works on my machine" stops being an excuse.

### How a CodeBuild run works

```text
start build → fresh container from the build image → download source
           → install → pre_build → build → post_build
           → upload artifacts to S3 → send logs to CloudWatch → container deleted
```

Nothing carries over between builds unless you use the cache. That is what makes results repeatable.

### A buildspec, line by line

```yaml
version: 0.2

phases:
  install:
    runtime-versions:
      python: 3.12              # pick the language version
    commands:
      - pip install -r requirements.txt
  build:
    commands:
      - python -m pytest --junitxml=reports/junit.xml

reports:
  unit-tests:                   # shows pass/fail counts in the console
    files: [reports/junit.xml]
    file-format: JUNITXML

artifacts:
  files: [app.py, requirements.txt]   # what to keep after the build

cache:
  paths: ["/root/.cache/pip/**/*"]    # reuse downloads next time
```

If any command exits with an error, the phase fails and the build is marked **FAILED**.

### Useful built-in variables

| Variable | Contains |
| --- | --- |
| `CODEBUILD_RESOLVED_SOURCE_VERSION` | The commit ID being built |
| `CODEBUILD_BUILD_NUMBER` | Increasing build number |
| `CODEBUILD_SRC_DIR` | Folder where the source was downloaded |
| `AWS_REGION` | Region of the build |

Use the commit ID to tag images and artifacts, so you always know which code is inside.

### Secrets in builds

Never write passwords in a buildspec. Reference them instead:

```yaml
env:
  parameter-store:
    DB_URL: /aws30/app/db_url
  secrets-manager:
    API_TOKEN: aws30/app/api:token
```

CodeBuild fetches them with its service role and hides them in logs.

### Try it: run the tests before CodeBuild does

Always run the same commands locally first. If they fail on your machine, they will fail in CodeBuild:

```bash
cd day-14-codebuild/app
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
python -m pytest -q
```

Expected:

```text
..                                                    [100%]
2 passed in 0.12s
```

Now change `"ok"` to `"broken"` in `app.py` and run it again. One test fails with a clear message. This is exactly what you will see in the CodeBuild logs and report during the lab.

### Key terms

| Term | Plain meaning |
| --- | --- |
| Project | Settings: source, build image, compute size, service role, artifact location |
| `buildspec.yml` | The build recipe that lives in your repository |
| Phases | `install`, `pre_build`, `build`, `post_build`, run in order |
| Artifacts | Files saved after the build, here a ZIP in S3 |
| Reports | Test results (JUnit) shown as pass and fail counts in the console |
| Service role | IAM role CodeBuild assumes; it needs logs, S3 and report permissions |

### Common beginner mistakes

- Wrong indentation in YAML. Use spaces, never tabs.
- The buildspec path in the project does not match where the file lives.
- Forgetting to give the service role permission to write logs or artifacts.
- Installing everything from scratch every build. Turn on caching.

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
