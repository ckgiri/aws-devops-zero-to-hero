# Day 20: High Availability With an Application Load Balancer and Auto Scaling

## Overview

One server is one failure away from an outage. A load balancer spreads traffic across many servers, and Auto Scaling keeps the right number running. Today you build a web tier that survives a server dying and grows under load. By the end you have seen self-healing and scaling happen live.

One server is one failure away from an outage. A load balancer spreads traffic and stops sending it to unhealthy servers. Auto Scaling replaces failed servers and adds capacity when traffic grows, then removes it to save money. This pattern sits under most web applications on AWS.

## How it works

### Why one server is not enough

A single server goes down for many reasons: hardware failure, a bad deploy, a full disk, a zone outage, or simply too much traffic. The fix is to run several identical servers, spread them across zones, and put something in front that sends traffic only to healthy ones.

### How the load balancer works

```text
Users → ALB (one DNS name, in public subnets of 2+ zones)
        → listener on port 80 or 443
        → rule: default → target group "web"
        → health check every 15 s on /health
        → healthy targets only: server A (zone a), server B (zone b)
```

| Part | Example setting |
| --- | --- |
| Listener | HTTPS on 443, redirect 80 to 443 |
| Rule | `/api/*` to the API target group, everything else to web |
| Target group | Port 80, health check path `/health`, success code 200 |
| Deregistration delay | Wait 30 seconds for open requests before removing a server |

A server becomes **healthy** after 2 good checks in a row and **unhealthy** after 2 failures (in this lab's settings).

### How Auto Scaling works

The **launch template** is the recipe for one server: AMI, instance type, security group, IAM role, user data, IMDSv2. The **Auto Scaling group** uses it to keep the number of servers between a minimum and maximum:

```text
min 2   desired 2   max 4
server fails health check → terminated → replacement launched
CPU average rises above target → desired 3 → new server joins the target group
traffic drops → desired back to 2 → one server drained and terminated
```

With health check type **ELB**, the group replaces servers that the load balancer marks unhealthy, not only those with hardware problems.

### Scaling policies

| Policy | How it decides | Example |
| --- | --- | --- |
| Target tracking | Keeps a metric near a value | Average CPU 50% |
| Step scaling | Adds or removes set amounts at thresholds | +2 servers when CPU > 80% |
| Scheduled | Changes capacity at set times | Min 4 on weekdays 9:00 to 18:00 |
| Predictive | Forecasts daily patterns from history | Scale up before the morning peak |

Start with target tracking. It handles most cases and needs one number.

### Try it: watch a health check fail

After the lab is running, pick one instance and stop its web server through Session Manager:

```bash
sudo systemctl stop nginx
```

Then watch the target group:

```bash
TG=$(aws elbv2 describe-target-groups --names aws30-web --query 'TargetGroups[0].TargetGroupArn' --output text)
watch -n 5 "aws elbv2 describe-target-health --target-group-arn $TG \
  --query 'TargetHealthDescriptions[].[Target.Id,TargetHealth.State,TargetHealth.Reason]' --output text"
```

Within about 30 seconds the instance turns `unhealthy` with reason `Target.FailedHealthChecks`. The site keeps working from the other server. A few minutes later, Auto Scaling terminates the broken instance and launches a new one that becomes `healthy`.

### Key terms

| Term | Plain meaning |
| --- | --- |
| ALB | Layer 7 load balancer: routes HTTP by path, host and headers |
| NLB | Layer 4 load balancer: TCP and UDP, static IPs, very high throughput |
| Listener and rule | Port the ALB listens on, and where matching requests go |
| Target group | The set of targets plus the health check |
| Launch template | Instance blueprint: AMI, type, security group, user data, IMDSv2 |
| Health check type `ELB` | The group replaces instances the load balancer marks unhealthy |
| Target tracking | Keeps a metric near a value, like a thermostat |
| Instance refresh | Rolling replacement when the launch template changes |

### Common beginner mistakes

- Instance security group not allowing traffic from the ALB security group.
- Health check path that returns a redirect (301) instead of 200.
- Health check grace period shorter than the time user data needs, so new servers are killed in a loop.
- Max size equal to min size, so the group can never scale.

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | ALB about $0.0225 per hour plus LCUs; 2 to 4 t3.micro instances. About $0.10 for a 2-hour lab. **Destroy when done** | Terraform (Day 12), default VPC |

## What you will build

A web tier that survives instance failure and grows under load: an Application Load Balancer across all Availability Zones, an Auto Scaling group of 2 to 4 instances from a launch template, health checks that replace broken instances, and a target tracking policy that keeps average CPU at 50%.

```mermaid
flowchart TB
    U[Users] --> ALB[ALB aws30-alb :80]
    ALB --> TG[Target group /health]
    subgraph ASG[Auto Scaling group aws30-web: min 2, max 4]
        I1[EC2 AZ a]
        I2[EC2 AZ b]
        I3[EC2 added under load]
    end
    TG --> I1 & I2 & I3
    CW[CloudWatch CPU average] -->|target 50%| ASG
```

## Lab

### Step 1: Deploy

```bash
cd day-20-alb-and-auto-scaling/terraform
terraform init
terraform apply
```

[terraform/main.tf](terraform/main.tf) builds two security groups (the web group accepts traffic only from the ALB group), a Session Manager role, a launch template with [user-data.sh](terraform/user-data.sh), the ALB, target group, listener, Auto Scaling group and scaling policy. Wait about 3 minutes for targets to turn healthy.

### Step 2: Watch load balancing

```bash
../scripts/watch.sh "$(terraform output -raw alb_url)"
```

Answers alternate between instances in different zones.

### Step 3: Kill an instance

In another terminal:

```bash
aws ec2 terminate-instances --instance-ids <one-instance-id>
```

`watch.sh` keeps answering from the other instance. Within about 3 minutes the group launches a replacement.

### Step 4: Scale out under load

```bash
../scripts/stress.sh aws30-web
aws autoscaling describe-scaling-activities --auto-scaling-group-name aws30-web --max-items 5 \
  --query 'Activities[].{time:StartTime,what:Description}' --output table
```

CPU rises above 50%, and the group adds instances up to 4. About 15 minutes after the stress ends, it scales back in to 2.

### Step 5: Roll out a change

Change the `<h1>` text in `user-data.sh` and run `terraform apply`. The new launch template version triggers an instance refresh that replaces instances while keeping at least 50% healthy.

## Verify

```bash
aws elbv2 describe-target-health --target-group-arn \
  "$(aws elbv2 describe-target-groups --names aws30-web --query 'TargetGroups[0].TargetGroupArn' --output text)" \
  --query 'TargetHealthDescriptions[].{id:Target.Id,state:TargetHealth.State}' --output table
```

Expected: 2 targets `healthy` at rest, up to 4 during load.

## Cleanup

```bash
cd day-20-alb-and-auto-scaling/terraform && terraform destroy
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Targets stay `unhealthy` | Web security group must allow the ALB group; `/health` must return 200 |
| 502 Bad Gateway | No healthy targets yet; wait for user data to finish |
| 504 Gateway Timeout | Instance accepts the connection but answers too slowly; check the app |
| Instances replaced in a loop | Health check grace period too short for boot time |
| No scale-out | Stress did not run (check SSM command output) or the max size is reached |

## Production notes

- Use HTTPS listeners with an ACM certificate and redirect port 80 to 443.
- Put instances in private subnets with NAT or VPC endpoints; only the ALB is public.
- Add AWS WAF to the ALB for common web attacks.
- Spread at least two zones, and mix On-Demand and Spot with a mixed instances policy to cut cost.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Application Load Balancer guide](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/introduction.html)
- [Target tracking scaling policies](https://docs.aws.amazon.com/autoscaling/ec2/userguide/as-scaling-target-tracking.html)
- [Instance refresh](https://docs.aws.amazon.com/autoscaling/ec2/userguide/asg-instance-refresh.html)

Previous: [Day 19](../day-19-cloudtrail-and-config/README.md) · Next: [Day 21: RDS](../day-21-rds/README.md)
