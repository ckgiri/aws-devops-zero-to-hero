# Day 26: Running Containers on Amazon ECS With Fargate

## Overview

Running one container on a laptop is easy; running many copies reliably in production is not. Amazon ECS starts, watches, replaces and scales containers for you, and Fargate runs them without any servers to manage. Today you run the Day 25 image as a load-balanced service. You release new versions with no downtime and watch a bad release roll back on its own.

ECS is AWS's own container orchestrator: no control plane to pay for or upgrade. With Fargate there are no servers either; you pay per task vCPU and memory. Many teams run production on ECS because it is simpler than Kubernetes and integrates tightly with ALB, IAM and CloudWatch.

## How it works

### What an orchestrator does

Running `docker run` on one machine is easy. In production you need many copies, spread across zones, restarted when they crash, replaced when you release, connected to a load balancer and scaled with traffic. An **orchestrator** does all of that. ECS is AWS's orchestrator.

### How the ECS pieces fit

```text
Cluster aws30-cluster
└─ Service aws30-web  (desired count 2, rolling deployments, circuit breaker)
   ├─ Task (revision 3)  10.20.11.24  zone a  → registered in target group
   └─ Task (revision 3)  10.20.12.37  zone b  → registered in target group
Task definition aws30-web:3
   image 111122223333.dkr.ecr.us-east-1.amazonaws.com/aws30-web:a1b2c3d
   cpu 256, memory 512, port 8080, logs → /ecs/aws30-web
```

You never start tasks by hand in production. You change the task definition and update the service; the service does the rest.

### A task definition, in short

```json
{
  "family": "aws30-web",
  "cpu": "256", "memory": "512",
  "networkMode": "awsvpc",
  "executionRoleArn": "arn:aws:iam::111122223333:role/ecsTaskExecutionRole",
  "taskRoleArn": "arn:aws:iam::111122223333:role/aws30-web-task",
  "containerDefinitions": [{
    "name": "web",
    "image": "111122223333.dkr.ecr.us-east-1.amazonaws.com/aws30-web:a1b2c3d",
    "portMappings": [{ "containerPort": 8080 }],
    "environment": [{ "name": "APP_VERSION", "value": "v1" }],
    "logConfiguration": { "logDriver": "awslogs",
      "options": { "awslogs-group": "/ecs/aws30-web", "awslogs-region": "us-east-1", "awslogs-stream-prefix": "web" } }
  }]
}
```

Fargate sizes come in fixed pairs. 0.25 vCPU allows 0.5, 1 or 2 GB of memory. 1 vCPU allows 2 to 8 GB.

### What happens during a deployment

```text
new task definition revision registered
→ service starts 2 new tasks (max 200%)
→ waits until the load balancer marks them healthy
→ drains and stops 2 old tasks (min healthy 100%)
→ deployment COMPLETED
```

If new tasks keep failing to start or pass health checks, the **circuit breaker** marks the deployment `FAILED` and returns to the previous revision.

### Try it: look at what is running

After the lab deploys the service:

```bash
aws ecs list-tasks --cluster aws30-cluster --service-name aws30-web --query taskArns --output text
TASK=$(aws ecs list-tasks --cluster aws30-cluster --service-name aws30-web --query 'taskArns[0]' --output text)
aws ecs describe-tasks --cluster aws30-cluster --tasks $TASK \
  --query 'tasks[0].[lastStatus,healthStatus,availabilityZone,taskDefinitionArn]' --output table
aws ecs stop-task --cluster aws30-cluster --task $TASK --reason "self-healing test"
aws ecs describe-services --cluster aws30-cluster --services aws30-web \
  --query 'services[0].events[:3].message' --output text
```

After the stop, the service events say it started a new task to replace the stopped one. Within a minute the service is back to 2 running tasks, and the website never went down.

### Key terms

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

### Common beginner mistakes

- Confusing the execution role (pull image, write logs) with the task role (app permissions).
- Tasks in private subnets without NAT or VPC endpoints, so the image cannot be pulled.
- Container port in the task definition not matching the target group port.
- Choosing a CPU and memory pair Fargate does not support.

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
