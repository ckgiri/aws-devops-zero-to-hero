# Day 3: EC2 Fundamentals

## Overview

EC2 (Elastic Compute Cloud) gives you virtual servers, called instances, that start in about a minute. You choose the operating system, size and network, and pay per second while it runs. Today you launch a web server that installs itself at boot. You manage it without SSH keys or open ports, the way security teams prefer.

## How it works

### A computer you rent

An EC2 instance is a virtual computer running in an AWS data center. AWS splits large physical servers into smaller virtual ones, and each customer's instances are kept apart from everyone else's.

You can start one in about a minute, use it for an hour and delete it. You pay per second while it runs.

### What you choose when you launch

| Choice | What it means |
| --- | --- |
| AMI | The starting disk image: the operating system and any preinstalled software |
| Instance type | The size. `t3.micro` has 2 small CPUs and 1 GB of memory |
| Security group | A firewall around the instance. By default nothing can get in |
| User data | A script that runs once, the first time the instance starts |
| IAM role | Permissions for programs on the instance, with no stored password |

In this lab the user data script installs a web server for you. That means every new instance comes up ready, with nobody logging in to set it up.

### The metadata service

Every instance can ask a special internal address about itself: its ID, its zone and temporary credentials from its role. That is convenient, but a bug in a web app could be tricked into fetching those credentials for an attacker. **IMDSv2** makes the instance ask for a short-lived token first, which blocks most of these tricks. Always require it.

### Getting a shell without SSH

The traditional way in is SSH on port 22 with a key file. Keys get copied, shared and forgotten, and an open port 22 is scanned by bots all day.

**Session Manager** opens a shell through AWS instead. Port 22 stays closed, IAM decides who can connect, and every session is logged. You will use it on every server in this course.

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | One `t3.micro` for about an hour: free tier or a few cents | Days 1 and 2 |

### Instance families in plain words

The name of an instance type tells you a lot. Take `m7g.large`:

| Part | Meaning |
| --- | --- |
| `m` | Family: general purpose. Others are `t` (cheap, burstable), `c` (more CPU), `r` (more memory), `g` (GPU) |
| `7` | Generation. Higher is newer, usually faster and cheaper |
| `g` | Extra feature: AWS Graviton (ARM) processor. `a` is AMD, `i` is Intel, `d` adds local disk |
| `large` | Size. Each step up (`xlarge`, `2xlarge`) roughly doubles CPU, memory and price |

`t3.micro` and `t4g.micro` are fine for labs. They earn CPU credits while idle and spend them in short bursts, which suits small websites.

### Instance states and what you pay

| State | What is happening | Do you pay for the instance? |
| --- | --- | --- |
| pending | Starting up | No |
| running | Working | Yes, per second |
| stopping or stopped | Shut down; disk kept | No (but you still pay for the disk) |
| terminated | Deleted for good | No |

Stopping is like turning a laptop off: you can start it again later. Terminating is like throwing it away. A new start may give the instance a different public IP address.

### Security groups in one minute

A security group is a list of **allow** rules. For example:

| Direction | Port | Source | Meaning |
| --- | --- | --- | --- |
| Inbound | 80 | `0.0.0.0/0` | Anyone can open the website |
| Outbound | All | `0.0.0.0/0` | The server can download updates |

If no rule allows it, it is blocked. Replies to allowed requests always get through, so you do not need extra rules for them.

### Try it: launch your first instance in the console

Before the scripted lab, launch one by hand to see every setting:

1. Open **EC2**, then **Launch instance**.
2. Name: `aws30-first`. Image: **Amazon Linux 2023**. Type: `t3.micro`.
3. Key pair: **Proceed without a key pair**. You will not use SSH.
4. Network settings: create a security group that allows **HTTP** from anywhere. Do not add SSH.
5. Advanced details: set **Metadata version** to **V2 only (token required)**.
6. In **User data**, paste:

   ```bash
   #!/bin/bash
   dnf install -y nginx
   echo "<h1>Hello from $(hostname)</h1>" > /usr/share/nginx/html/index.html
   systemctl enable --now nginx
   ```

7. Click **Launch instance**. After about two minutes, open the instance's **Public IPv4 address** in your browser with `http://`.

You should see "Hello from ip-172-...". You just built a web server without logging in to it. Terminate `aws30-first` when you are done, then do the lab, which builds the same thing properly with a role and Session Manager.

### Common beginner mistakes

- Opening port 22 to `0.0.0.0/0`. Bots try to break in within minutes.
- Stopping instead of terminating, then paying for disks for months.
- Using `https://` with a server that only listens on port 80. The page just spins.
- Losing track of instances in other Regions. Check the Region selector.

## What you will build

A web server on EC2 that you never SSH into. It installs Nginx at boot from user data, requires IMDSv2, and you reach its shell through Systems Manager Session Manager instead of port 22.

```mermaid
flowchart LR
    You -->|HTTP 80| SG[Security group<br/>80 open, 22 closed]
    SG --> EC2[EC2 t3.micro<br/>Ubuntu 24.04 + Nginx]
    You -.->|Session Manager over HTTPS| SSM[Systems Manager]
    SSM -.-> EC2
    EC2 --- ROLE[Instance profile<br/>AmazonSSMManagedInstanceCore]
```

## Why it matters

EC2 is the base of most AWS compute. ECS, EKS nodes, Elastic Beanstalk and many managed services run on it. Knowing how an instance is built (AMI, type, network, role, user data, metadata) lets you debug everything above it.

Older tutorials open SSH to the world and download a key file. That is how servers get brute-forced and keys get lost. Session Manager needs no open ports and logs every session.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| AMI | Amazon Machine Image: the disk template the instance boots from |
| Instance type | CPU, memory and network size, for example `t3.micro` (2 vCPU, 1 GiB) |
| User data | A script that runs once at first boot, via cloud-init |
| Instance profile | The wrapper that attaches an IAM role to an instance |
| IMDS | Instance Metadata Service at `169.254.169.254`. IMDSv2 requires a session token. |
| Security group | Stateful firewall attached to the instance's network interface |
| Session Manager | Browser or CLI shell access through the SSM agent, no SSH needed |

## Lab

```bash
export AWS_PROFILE=aws30 AWS_REGION=ap-south-1
```

### Step 1: Role for Session Manager

```bash
aws iam create-role --role-name aws30-ec2-ssm \
  --assume-role-policy-document file://../day-02-iam-deep-dive/policies/trust-ec2.json \
  --tags Key=project,Value=aws-30-days
aws iam attach-role-policy --role-name aws30-ec2-ssm \
  --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam create-instance-profile --instance-profile-name aws30-ec2-ssm
aws iam add-role-to-instance-profile --instance-profile-name aws30-ec2-ssm --role-name aws30-ec2-ssm
sleep 10   # instance profiles take a few seconds to become usable
```

### Step 2: Security group with port 80 only

```bash
VPC_ID=$(aws ec2 describe-vpcs --filters Name=isDefault,Values=true --query "Vpcs[0].VpcId" --output text)
SG_ID=$(aws ec2 create-security-group --group-name aws30-web --description "Day 3 web" \
  --vpc-id $VPC_ID --query GroupId --output text)
aws ec2 authorize-security-group-ingress --group-id $SG_ID --protocol tcp --port 80 --cidr 0.0.0.0/0
```

No rule for port 22. Session Manager uses an outbound HTTPS connection from the agent.

### Step 3: Launch

[user-data.sh](user-data.sh) installs Nginx and writes a page showing the instance ID, read through IMDSv2.

```bash
AMI_ID=$(aws ssm get-parameter \
  --name /aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id \
  --query Parameter.Value --output text)

INSTANCE_ID=$(aws ec2 run-instances \
  --image-id $AMI_ID --instance-type t3.micro \
  --security-group-ids $SG_ID \
  --iam-instance-profile Name=aws30-ec2-ssm \
  --metadata-options HttpTokens=required,HttpEndpoint=enabled \
  --user-data file://user-data.sh \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=aws30-web},{Key=project,Value=aws-30-days}]' \
                       'ResourceType=volume,Tags=[{Key=project,Value=aws-30-days}]' \
  --query "Instances[0].InstanceId" --output text)

aws ec2 wait instance-status-ok --instance-ids $INSTANCE_ID
PUBLIC_IP=$(aws ec2 describe-instances --instance-ids $INSTANCE_ID \
  --query "Reservations[0].Instances[0].PublicIpAddress" --output text)
curl -s http://$PUBLIC_IP
```

### Step 4: Shell without SSH

Install the [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html), then:

```bash
aws ssm start-session --target $INSTANCE_ID
# inside the instance:
systemctl is-active nginx
sudo tail -n 5 /var/log/cloud-init-output.log
exit
```

### Step 5: Prove IMDSv1 is blocked

From the Session Manager shell:

```bash
curl -s -o /dev/null -w "%{http_code}\n" http://169.254.169.254/latest/meta-data/   # IMDSv1: 401
TOKEN=$(curl -s -X PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 60")
curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id
```

## Verify

```text
<h1>Day 3: hello from i-0abc123example</h1>
<p>Availability zone: ap-south-1a</p>
```

Inside the instance: `active` for Nginx, `401` for the IMDSv1 call, and the instance ID for the IMDSv2 call.

## Cleanup

Run [cleanup.sh](cleanup.sh) (set `KEEP_ROLE=yes` to keep the role for Day 4), or:

```bash
aws ec2 terminate-instances --instance-ids $INSTANCE_ID
aws ec2 wait instance-terminated --instance-ids $INSTANCE_ID
aws ec2 delete-security-group --group-id $SG_ID
aws iam remove-role-from-instance-profile --instance-profile-name aws30-ec2-ssm --role-name aws30-ec2-ssm
aws iam delete-instance-profile --instance-profile-name aws30-ec2-ssm
aws iam detach-role-policy --role-name aws30-ec2-ssm --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore
aws iam delete-role --role-name aws30-ec2-ssm
```

Keep the role if you continue to Day 4 today. Day 4 reuses it.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| `curl` hangs | User data still running. Wait two minutes. Check the security group has port 80. |
| Instance not in Session Manager | Role missing, or the instance has no route to the internet (needs a public IP or VPC endpoints). Wait 5 minutes after boot. |
| `start-session` says plugin not found | Install the Session Manager plugin |
| `InvalidParameterValue` on instance profile | Profile not ready yet. Wait 10 seconds and retry. |

## Production notes

- Launch through launch templates and Auto Scaling groups (Day 20), not one by one.
- Bake common software into your own AMI with EC2 Image Builder or Packer. User data should be short.
- Set IMDSv2 as the account default: `aws ec2 modify-instance-metadata-defaults --http-tokens required`.
- Turn on Session Manager logging to CloudWatch Logs or S3 for an audit trail.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Amazon EC2 user guide](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/concepts.html)
- [Use IMDSv2](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configuring-IMDS-existing-instances.html)
- [Session Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager.html)

Previous: [Day 2](../day-02-iam-deep-dive/README.md) · Next: [Day 4: EC2 storage, AMIs and patching](../day-04-ebs-amis-and-patching/README.md)
