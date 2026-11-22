# Day 25: Containers With Docker and Amazon ECR

## Overview

A container packages an app with everything it needs to run, so it behaves the same on a laptop, in CI and in production. Docker builds and runs containers, and Amazon ECR stores their images privately in AWS. Today you build a small, secure image and push it to ECR, by hand and from CI. By the end you have the image that Days 26 and 27 run.

Containers package an app with its runtime, so it runs the same on a laptop, in CI and in production. ECS (Day 26) and EKS (Day 27) both start from an image in a registry. Small, non-root, scanned images reduce attack surface, start faster and cost less to store.

## How it works

### Why containers

Apps break when environments differ: another Python version, a missing system library, a different setting. A container image carries the app **and** everything it needs, so it runs the same everywhere.

| | Virtual machine | Container |
| --- | --- | --- |
| Contains | Full operating system plus app | App plus libraries; shares the host kernel |
| Starts in | Minutes | Seconds |
| Size | Gigabytes | Megabytes to a few hundred MB |
| Isolation | Strong (separate kernel) | Good (separate processes, filesystem, network) |

### A Dockerfile, explained

```dockerfile
FROM python:3.13-slim                 # start from a small Python image
WORKDIR /app                          # work in /app inside the image
COPY requirements.txt .               # copy the dependency list first...
RUN pip install --no-cache-dir -r requirements.txt   # ...so this layer is cached
COPY app.py .                         # code changes only rebuild from here
USER 10001                            # do not run as root
EXPOSE 8080                           # documents the port
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "app:app"]   # what runs at start
```

Each instruction creates a **layer**. Docker reuses unchanged layers, so the order matters: things that change rarely go first, your code goes last.

### Everyday Docker commands

| Command | What it does |
| --- | --- |
| `docker build -t aws30-web:dev .` | Build an image from the Dockerfile in this folder |
| `docker images` | List local images and sizes |
| `docker run -d -p 8080:8080 --name web aws30-web:dev` | Start a container, map port 8080 |
| `docker ps` | List running containers |
| `docker logs -f web` | Follow its output |
| `docker exec -it web sh` | Open a shell inside it |
| `docker stop web && docker rm web` | Stop and remove it |

### Images, tags and registries

An image name has three parts:

```text
111122223333.dkr.ecr.us-east-1.amazonaws.com / aws30-web : a1b2c3d
└──────────── registry ─────────────────────┘ └ repo ┘   └ tag ┘
```

**ECR** is the registry. Tag images with the Git commit, not `latest`, so every running container can be traced to exact code. With **immutable tags**, a tag can never be overwritten.

### Try it: build, run and look inside

```bash
cd day-25-docker-and-ecr/app
docker build -t aws30-web:dev .
docker run -d -p 8080:8080 -e APP_VERSION=dev --name web aws30-web:dev
curl -s localhost:8080/health
docker exec web id
docker history aws30-web:dev --format '{{.Size}}\t{{.CreatedBy}}' | head
docker stop web && docker rm web
```

`id` prints `uid=10001`: the app is not root. `docker history` lists the layers and their sizes, so you can see which step makes the image big. Change one line in `app.py` and build again: Docker reports `CACHED` for the dependency install and only rebuilds the last layers.

### Key terms

| Term | Plain meaning |
| --- | --- |
| Image and container | Image: read-only template in layers. Container: a running instance of it |
| Layer cache | Unchanged steps are reused; copy `requirements.txt` before code so dependency installs are cached |
| Multi-stage build | Build tools stay in the first stage; the final image has only runtime files |
| Non-root user | Limits damage if the app is compromised; many platforms require it |
| Tag and digest | Tag is a name (`a1b2c3d`); digest (`sha256:...`) is the exact content |
| Immutable tags | A tag cannot be overwritten, so `a1b2c3d` always means the same image |
| Basic and enhanced scanning | CVE scan on push; enhanced uses Amazon Inspector continuously |

### Common beginner mistakes

- Copying all code before installing dependencies, so every change reinstalls everything.
- Forgetting `.dockerignore`, so `.git`, `.venv` and secrets end up in the image.
- Running as root because the base image does.
- Building on an ARM laptop and running on x86 servers: `exec format error`. Use `--platform linux/amd64`.

| Time | Cost | You need |
| --- | --- | --- |
| 75 minutes | ECR storage $0.10 per GB a month (free tier 500 MB private for 12 months); basic scanning free | Docker Desktop or Docker Engine, AWS CLI |

## What you will build

A production-style container image for a Python web app: multi-stage build, non-root user, health check, version from a build argument. You push it to a private ECR repository with immutable tags, scan on push and a lifecycle policy, then automate the push from GitHub Actions with OIDC.

```mermaid
flowchart LR
    C[app/ + Dockerfile] -->|docker build| I[Image aws30-web:commit]
    I -->|docker run| L[Local test :8080]
    I -->|docker push| R[ECR aws30-web: immutable tags]
    R --> S[Scan on push]
    R --> P[Lifecycle: keep 10]
    GH[GitHub Actions + OIDC] -->|build-push-action| R
    R --> N[Day 26 ECS, Day 27 EKS]
```

## Lab

### Step 1: Build and run locally

```bash
cd day-25-docker-and-ecr/app
docker build -t aws30-web:local --build-arg APP_VERSION=local .
docker run --rm -d -p 8080:8080 --name aws30-web aws30-web:local
curl -s localhost:8080/health
docker exec aws30-web id          # uid=10001(app): not root
docker images aws30-web           # about 150 MB
docker stop aws30-web
```

Read the [Dockerfile](app/Dockerfile): two stages, dependencies cached before the code, `USER 10001`, `HEALTHCHECK`, config through environment variables.

### Step 2: Push to ECR

```bash
./day-25-docker-and-ecr/scripts/push-to-ecr.sh
```

[scripts/push-to-ecr.sh](scripts/push-to-ecr.sh) creates the repository the first time with immutable tags, scan on push and [policies/lifecycle-policy.json](policies/lifecycle-policy.json), logs Docker in with a 12-hour token, builds for `linux/amd64`, pushes and prints the scan summary.

### Step 3: Prove tags are immutable

```bash
./day-25-docker-and-ecr/scripts/push-to-ecr.sh v1
./day-25-docker-and-ecr/scripts/push-to-ecr.sh v1    # fails: ImageTagAlreadyExistsException
```

### Step 4 (optional): Push from GitHub Actions

Create an OIDC role as on Day 13 with the ECR push permissions listed in [workflow-examples/docker-ecr.yml](workflow-examples/docker-ecr.yml), set the `AWS_ECR_PUSH_ROLE_ARN` repository variable and copy the workflow into `.github/workflows/`. Each push to `main` builds with layer caching and pushes `aws30-web:<commit sha>`.

## Verify

```bash
aws ecr describe-images --repository-name aws30-web \
  --query 'sort_by(imageDetails,&imagePushedAt)[].{tags:imageTags[0],mb:imageSizeInBytes,scan:imageScanStatus.status}' --output table
```

Expected: your tags, about 50 MB compressed, scan `COMPLETE`. Keep the repository for Days 26 and 27.

## Cleanup

After Day 27:

```bash
./day-25-docker-and-ecr/scripts/cleanup.sh
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `no basic auth credentials` on push | Run the `get-login-password` login again; tokens last 12 hours |
| `exec format error` on ECS or EKS | Built on Apple silicon for arm64; build with `--platform linux/amd64` or use arm64 tasks |
| Build reinstalls packages every time | Copy code after `pip install`, so code changes do not break the cache |
| `ImageTagAlreadyExistsException` | Immutable tags working; use a new tag such as the commit ID |
| Container exits at once | Run `docker logs`; often a missing environment variable or wrong `CMD` |

## Production notes

- Tag images with the Git commit and deploy by digest for exact repeatability.
- Use enhanced scanning (Amazon Inspector) and fail CI on critical findings.
- Pin base images by digest and rebuild weekly to get security patches.
- Share images across accounts with repository policies instead of copying them.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Dockerfile best practices](https://docs.docker.com/build/building/best-practices/)
- [Amazon ECR lifecycle policies](https://docs.aws.amazon.com/AmazonECR/latest/userguide/LifecyclePolicies.html)
- [ECR image scanning](https://docs.aws.amazon.com/AmazonECR/latest/userguide/image-scanning.html)

Previous: [Day 24](../day-24-sqs-sns-eventbridge/README.md) · Next: [Day 26: ECS on Fargate](../day-26-ecs-fargate/README.md)
