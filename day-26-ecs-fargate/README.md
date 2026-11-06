# Day 26: Running Containers on Amazon ECS With Fargate

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | Two tasks of 0.25 vCPU / 0.5 GB about $0.025 per hour, ALB about $0.0225 per hour. About $0.10 for a 2-hour lab. **Delete when done** | Image in ECR from Day 25, default VPC |

## What you will build

The Day 25 image running as an ECS service on Fargate: two tasks behind an Application Load Balancer, logs in CloudWatch, rolling deployments with a circuit breaker that rolls back bad releases, CPU-based auto scaling from 2 to 6 tasks, and a shell into a running container with ECS Exec.

```mermaid
flowchart LR
    U[Users] --> ALB[ALB aws30-ecs-alb :80]
    ALB --> TG[Target group type ip /health]
    subgraph C[ECS cluster aws30-cluster]
        S[Service aws30-web: desired 2, max 6]
        T1[Fargate task AZ a]
        T2[Fargate task AZ b]
    end
    TG --> T1 & T2
    S --> T1 & T2
    ECR[(ECR aws30-web)] -->|pull| T1 & T2
    T1 & T2 --> L[CloudWatch Logs /ecs/aws30-web]
```

## Why it matters

ECS is AWS's own container orchestrator: no control plane to pay for or upgrade. With Fargate there are no servers either; you pay per task vCPU and memory. Many teams run production on ECS because it is simpler than Kubernetes and integrates tightly with ALB, IAM and CloudWatch.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Cluster | Logical group of services and tasks |
| Task definition | Blueprint: image, CPU, memory, ports, environment, logs, roles. Versioned as revisions |
| Task | One running copy of a task definition |
| Service | Keeps N tasks running, registers them with the load balancer, deploys new revisions |
| Fargate and EC2 launch types | Fargate: AWS runs the hosts. EC2: you manage the instances, cheaper at scale |
| Execution role and task role | Execution role: ECS pulls images and writes logs. Task role: what your code may call |
| `awsvpc` networking | Each task gets its own network interface and security group |
| Circuit breaker | Stops a failing deployment and rolls back to the last working revision |

## Lab

### Step 1: Deploy

```bash
IMAGE_URI=<account>.dkr.ecr.us-east-1.amazonaws.com/aws30-web:<tag> \
  ./day-26-ecs-fargate/scripts/deploy.sh
```

[templates/ecs-service.yaml](templates/ecs-service.yaml) creates the cluster, log group, both roles, the task definition, security groups (tasks accept traffic only from the ALB), the ALB and the service. Open the printed URL: reload a few times and the container name changes.

### Step 2: Release a new version

```bash
IMAGE_URI=... APP_VERSION=v2 APP_COLOR=#1d8102 ./day-26-ecs-fargate/scripts/deploy.sh
./day-26-ecs-fargate/scripts/status.sh
```

A new task definition revision is registered. ECS starts 2 new tasks, waits until they are healthy, then drains the old ones. The page turns green with no downtime.

### Step 3: Ship a broken release

```bash
IMAGE_URI=<account>.dkr.ecr.us-east-1.amazonaws.com/aws30-web:does-not-exist \
  ./day-26-ecs-fargate/scripts/deploy.sh
```

Tasks fail to start (`CannotPullContainerError`). The circuit breaker marks the deployment `FAILED` and rolls back to v2. CloudFormation also rolls the stack back. The site stays up the whole time.

### Step 4: Shell into a task

Install the [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html), then:

```bash
TASK=$(aws ecs list-tasks --cluster aws30-cluster --service-name aws30-web --query 'taskArns[0]' --output text)
aws ecs execute-command --cluster aws30-cluster --task "$TASK" --container web --interactive --command "/bin/sh"
```

### Step 5: Logs

```bash
aws logs tail /ecs/aws30-web --follow
```

## Verify

```bash
./day-26-ecs-fargate/scripts/status.sh
```

Expected: `running: 2`, one deployment `COMPLETED`, recent events saying the service reached a steady state.

## Cleanup

```bash
./day-26-ecs-fargate/scripts/cleanup.sh
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `CannotPullContainerError` | Image URI or tag wrong, or tasks have no route to ECR (public IP or NAT or VPC endpoints needed) |
| Tasks start then stop, target unhealthy | App does not answer `/health` on 8080, or task security group blocks the ALB |
| `ResourceInitializationError: unable to retrieve secret` | Execution role lacks access to the secret or parameter |
| Deployment stuck `IN_PROGRESS` | New tasks keep failing health checks; read service events with `status.sh` |
| ECS Exec `TargetNotConnectedException` | Plugin missing, `EnableExecuteCommand` off when the task started, or task role lacks `ssmmessages` |

## Production notes

- Run tasks in private subnets with VPC endpoints for ECR, S3 and CloudWatch Logs, or a NAT gateway.
- Pass secrets with the `secrets` field from Secrets Manager or Parameter Store (Day 28), never as plain environment variables.
- Use Fargate Spot for interruption-tolerant work to save up to 70%.
- For blue/green with test traffic, use the ECS native blue/green deployment strategy or CodeDeploy.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Amazon ECS developer guide](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/Welcome.html)
- [Deployment circuit breaker](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/deployment-circuit-breaker.html)
- [ECS Exec](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/ecs-exec.html)

Previous: [Day 25](../day-25-docker-and-ecr/README.md) · Next: [Day 27: Amazon EKS](../day-27-eks/README.md)
