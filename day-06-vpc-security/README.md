# Day 6: VPC Security: Security Groups, NACLs and Flow Logs

## Overview

A network needs guards as well as walls. Security groups protect each server, network ACLs protect each subnet, and flow logs record who tried to connect. Today you set up all three for a three-tier app. By the end you can explain why a connection was allowed or blocked.

A VPC alone does not stop traffic between subnets: the local route connects everything. Security groups decide which service may talk to which. NACLs give a blunt subnet-wide block. Flow logs tell you what actually happened when something cannot connect, or when something connects that should not.

## How it works

### Two layers of protection

A VPC gives you walls. Inside those walls you still need guards that decide which connections are allowed. AWS gives you two kinds.

A **security group** guards one network interface: one server, task or database. A **network ACL** guards a whole subnet. The comparison table under Key terms shows the differences side by side.

Most teams do almost everything with security groups and leave network ACLs open, adding a deny rule only when needed.

### Stateful and stateless, with an example

Your browser connects to a web server on port 80. The browser picks a random high port, such as 50123, for the reply.

- A **security group** remembers the connection. The reply to port 50123 goes back without any extra rule.
- A **network ACL** does not remember. You need an outbound rule that allows ports 1024 to 65535 (the "ephemeral" range) or replies are dropped.

This is the most common reason a new network ACL "breaks everything".

### Security groups that reference each other

A rule can point to another security group instead of an IP address. For a three-tier app:

| Security group | Inbound rule |
| --- | --- |
| `alb-sg` | Port 443 from `0.0.0.0/0` (everyone) |
| `app-sg` | Port 8080 from `alb-sg` |
| `db-sg` | Port 5432 from `app-sg` |

Now any server in `app-sg` can reach the database, even when servers are replaced and get new IP addresses. Nothing else can, even if it knows the database address.

### Flow logs: who knocked on the door

**VPC flow logs** record each connection attempt: source and destination address, port, protocol, and whether it was `ACCEPT` or `REJECT`. They do not record the content of the traffic.

A flow log line looks like this:

```text
2 111122223333 eni-0a1b2c 203.0.113.7 10.20.1.15 51544 22 6 1 40 1720000000 1720000060 REJECT OK
```

Read it as: someone at `203.0.113.7` tried to reach port 22 on `10.20.1.15` and was rejected. You will see many of these from bots scanning the internet.

### Try it: see a security group block and allow

With any running instance that has a web server (Day 3), do this:

1. Open the instance's security group and **remove** the port 80 rule.
2. Reload the page in your browser. It now spins and times out. A timeout, rather than an error page, usually means a firewall dropped the request.
3. Add the rule back with source **My IP**. The page works for you, and only for you.

Then check from the CLI which rules a group has:

```bash
aws ec2 describe-security-groups --group-ids sg-0123456789abcdef0 \
  --query 'SecurityGroups[0].IpPermissions[].[FromPort,ToPort,IpRanges[].CidrIp|[0],UserIdGroupPairs[].GroupId|[0]]' \
  --output table
```

### Key terms

| | Security group | Network ACL |
| --- | --- | --- |
| Attached to | Network interface | Subnet |
| State | Stateful: replies allowed automatically | Stateless: replies need their own rule |
| Rules | Allow only | Allow and deny, numbered, lowest first |
| Default | Deny all in, allow all out | Default NACL allows all; custom NACL denies all |
| Best use | Service-to-service access | Emergency blocks, compliance guardrails |

| Term | Plain meaning |
| --- | --- |
| Security group reference | A rule source that is another security group, so membership follows instances |
| Ephemeral ports | High ports (1024 to 65535) clients use for replies. NACLs must allow them. |
| Flow log | A record per network flow: source, destination, ports, bytes, ACCEPT or REJECT |

### Common beginner mistakes

- Opening a database port to `0.0.0.0/0` "for testing" and forgetting it.
- Adding a deny rule to a security group. They cannot deny; use a network ACL.
- Forgetting the ephemeral port range in network ACL rules.
- Reading a timeout as "the app is down" when it is really a firewall rule.

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | Security groups and NACLs are free. Flow logs to CloudWatch Logs cost a little per GB ingested; a lab produces kilobytes. | Day 5 VPC (`vpc-ids.env`) |

## What you will build

- Three security groups for a three-tier app that reference each other instead of IP ranges.
- A network ACL that blocks one bad IP range at the subnet edge.
- VPC Flow Logs into CloudWatch Logs, and a query that finds rejected traffic.

```mermaid
flowchart LR
    I((Internet)) -->|443| ALB["sg-alb<br/>443 from 0.0.0.0/0"]
    ALB -->|8080| APP["sg-app<br/>8080 from sg-alb"]
    APP -->|5432| DB["sg-db<br/>5432 from sg-app"]
    NACL["NACL on public subnets<br/>DENY 203.0.113.0/24"] -.-> ALB
    FL[Flow logs] -.-> CW[(CloudWatch Logs)]
```

## Lab

```bash
export AWS_PROFILE=aws30 AWS_REGION=ap-south-1
cd day-05-vpc-from-scratch && source vpc-ids.env && cd ../day-06-vpc-security
```

### Step 1: Tiered security groups

```bash
bash create-security-groups.sh
```

[create-security-groups.sh](create-security-groups.sh) creates `aws30-sg-alb`, `aws30-sg-app` and `aws30-sg-db`. Only the ALB group has an IP-based rule. The others reference the group in front of them.

### Step 2: Block a range with a NACL

```bash
bash create-nacl.sh
```

[create-nacl.sh](create-nacl.sh) creates a custom NACL for the public subnets with:

| Rule # | Direction | Action | Source / dest | Ports |
| --- | --- | --- | --- | --- |
| 50 | In | DENY | `203.0.113.0/24` | All |
| 100 | In | ALLOW | `0.0.0.0/0` | 443 |
| 110 | In | ALLOW | `0.0.0.0/0` | 1024 to 65535 (replies) |
| 100 | Out | ALLOW | `0.0.0.0/0` | All |

`203.0.113.0/24` is a documentation range. Replace it with a real abusive range when you need this.

### Step 3: Flow logs

```bash
bash enable-flow-logs.sh
```

[enable-flow-logs.sh](enable-flow-logs.sh) creates a log group with 3-day retention, a role that the flow logs service assumes ([policies/](policies/)), and a flow log for the whole VPC capturing all traffic.

Launch any instance in the VPC (Day 3 steps, in `public-a` with a public IP), wait 10 minutes, then query:

```bash
aws logs start-query --log-group-name /aws30/vpc-flow-logs \
  --start-time $(($(date +%s) - 3600)) --end-time $(date +%s) \
  --query-string 'fields srcAddr, dstPort, action | filter action = "REJECT" | stats count(*) as hits by srcAddr, dstPort | sort hits desc | limit 10'
# then, with the returned queryId:
aws logs get-query-results --query-id <query-id>
```

## Verify

- `aws ec2 describe-security-groups --filters Name=tag:project,Values=aws-30-days` shows the app rule's source is `sg-...`, not a CIDR.
- The flow log query returns rows like `REJECT` from unknown internet addresses to port 22 or 23. That is internet background scanning, blocked by your security group.

## Cleanup

```bash
bash cleanup.sh
```

Deletes the flow log, log group, role, NACL (restoring default associations) and the three security groups. Then run Day 5's cleanup if you are done with the VPC.

## Troubleshooting

| Problem | Cause |
| --- | --- |
| Connections time out after adding a NACL | Missing inbound ephemeral port rule for replies |
| `DependencyViolation` deleting a security group | Another group's rule references it, or an ENI still uses it. Delete in order db, app, alb. |
| No flow log data | Wait 10 minutes. Check the role trust policy names `vpc-flow-logs.amazonaws.com`. |

## Production notes

- Restrict security group egress for sensitive tiers. The default allows all outbound.
- Send flow logs to S3 for long retention and query them with Athena; CloudWatch Logs is easier for short-term debugging.
- Use AWS Firewall Manager or AWS Config rules to catch `0.0.0.0/0` on port 22 or 3389 across accounts.
- VPC Reachability Analyzer explains why two resources cannot talk, without sending traffic.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Security groups](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html)
- [Network ACLs](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-network-acls.html)
- [VPC Flow Logs](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs.html)

Previous: [Day 5](../day-05-vpc-from-scratch/README.md) · Next: [Day 7: Route 53](../day-07-route53-dns/README.md)
