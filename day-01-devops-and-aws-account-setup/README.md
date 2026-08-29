# Day 1: DevOps, AWS and a Safe Account Setup

## Overview

DevOps is a way of working where the people who write software and the people who run it share one goal: ship changes quickly and safely. AWS (Amazon Web Services) rents you computers, storage and networks over the internet, so you never buy hardware. Today you learn what DevOps means in practice and set up an AWS account the way companies do. By the end of the day you have a protected account, a spending alarm and a terminal that can talk to AWS.

## How it works

### What DevOps means

In many companies, one team writes the code and another team runs it on servers. When something breaks, each side blames the other, and releases happen slowly because nobody trusts them.

DevOps joins the two. The same team builds the software, releases it, watches how it behaves and fixes it. To do that often and safely, the team automates the boring steps: building, testing and deploying.

You can picture the work as a loop:

```text
plan → code → build → test → release → deploy → monitor → back to plan
```

The rest of this course teaches the AWS tools for each step of that loop.

### What the cloud is

Without the cloud, you buy servers, put them in a room, keep them cool and repair them. You pay for them even when nobody uses them.

With the cloud, you rent computers, storage and networks from a provider such as AWS. You start them in minutes, pay only while they run, and switch them off when you are done.

### How AWS is organized

AWS runs data centers all over the world, grouped into **Regions**. A Region is a geographic area, such as Mumbai (`ap-south-1`) or North Virginia (`us-east-1`). You choose the Region for everything you create, usually the one closest to your users.

Each Region has several **Availability Zones**. These are separate data centers with their own power and network, a few kilometres apart. If you run your app in two zones and one has a power cut, the other keeps working.

### Why we start with security

The email address you sign up with becomes the **root user**. It can do anything, including deleting the account, so attackers love it. You will protect it with MFA and then never use it for daily work.

For daily work you will use **IAM Identity Center**. You sign in through a web page and get credentials that expire after a few hours. If they leak, they soon stop working.

Finally, you will set a **budget alarm**. It emails you if your bill starts to grow, so a forgotten server never becomes a nasty surprise.

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | Free | An email address, a phone, a payment card |

## What you will do today

- Understand what DevOps is and where AWS fits.
- Create an AWS account and lock down the root user.
- Set a budget alarm before you create any resource.
- Sign in to the AWS CLI with short-lived credentials. No access keys.

```mermaid
flowchart LR
    R[Root user<br/>MFA, then locked away] --> B[Budget alarm<br/>5 USD]
    B --> IC[IAM Identity Center<br/>your daily admin user + MFA]
    IC --> CLI[aws sso login<br/>credentials expire in hours]
```

## Why it matters

DevOps is a way of working where the same team builds, ships and runs software, using automation to do it often and safely. In practice that means: code in Git, automated tests, automated deployments, infrastructure written as code, and monitoring that tells you when something breaks.

AWS is where much of that software runs. Every later day builds on the account you set up today, so the setup must be safe. The most common beginner disasters are a leaked access key and a forgotten resource. Today prevents both.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| DevOps | Development and operations working as one team, with automation |
| CI | Continuous Integration: every change is built and tested automatically |
| CD | Continuous Delivery or Deployment: every tested change can be (or is) released automatically |
| Root user | The email login that created the account. Unlimited power. |
| MFA | A second sign-in factor: an authenticator app or a security key |
| IAM Identity Center | AWS's service for human sign-in with short-lived credentials |
| Region | A geographic area with several data centre groups, such as `ap-south-1` (Mumbai) |

## Lab

### Step 1: Create the account

Go to the AWS sign-up page. Use an email address only you control. Pick the Basic support plan, which is free.

### Step 2: Protect the root user

1. Sign in as root.
2. Account menu (top right), then **Security credentials**.
3. **Assign MFA device**. A hardware key or authenticator app both work.
4. Confirm there are **no access keys** for root. If any exist, delete them.

### Step 3: Budget alarm

1. Open **Billing and Cost Management**, then **Budgets**, then **Create budget**.
2. Choose **Use a template**, then **Monthly cost budget**.
3. Amount: `5` USD. Email: yours.

You get emails at 85% and 100% of actual spend, and when the forecast passes 100%.

### Step 4: Your daily admin user

1. Open **IAM Identity Center**. Choose **Enable**. If asked, enable it with AWS Organizations.
2. **Users**, then **Add user**. Use your name and email. Accept the invitation email and set up MFA.
3. **Permission sets**, then **Create permission set**, then **Predefined**, then `AdministratorAccess`.
4. **AWS accounts**, select your account, **Assign users or groups**, pick your user and the permission set.
5. Copy the **AWS access portal URL** from the Identity Center dashboard. Bookmark it. Sign out of root.

### Step 5: Install the CLI and sign in

```bash
# Linux x86_64. See PREREQUISITES.md for other systems.
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o awscliv2.zip
unzip -q awscliv2.zip && sudo ./aws/install
aws --version

aws configure sso
# SSO session name: aws30
# SSO start URL: <your access portal URL>
# SSO region: <the region where you enabled Identity Center>
# Then pick your account and AdministratorAccess
# CLI default region: ap-south-1, output: json, profile name: aws30

export AWS_PROFILE=aws30
aws sso login
```

### Step 6: Check it

Run the [setup check script](scripts/check-setup.sh):

```bash
bash scripts/check-setup.sh
```

## Verify

```text
AWS CLI: aws-cli/2.x.x Python/3.x.x Linux/... exe/x86_64.ubuntu.24
Caller:  arn:aws:sts::<account-id>:assumed-role/AWSReservedSSO_AdministratorAccess_<id>/<you>
OK: using short-lived SSO credentials
OK: no long-lived access keys in ~/.aws/credentials
Region:  ap-south-1
```

If the caller ends in `:root`, you are signed in as root. Stop and fix that first.

## Cleanup

Nothing to delete. Keep the budget and Identity Center user for the whole course.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| `Error loading SSO Token: Token for aws30 does not exist` | Run `aws sso login` again. Tokens expire after a few hours. |
| `The config profile (aws30) could not be found` | Run `aws configure sso` and name the profile `aws30`. |
| Identity Center asks to create an Organization | That is normal. It is free. |
| Budget page says data is not ready | New accounts take up to 24 hours to show cost data. |

## Production notes

- Companies use a separate AWS account per environment (dev, test, prod), under AWS Organizations, with Identity Center for people.
- Root credentials are stored offline, often with two people needed to use them.
- Programs never use human credentials. Day 2 covers roles.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [AWS: Root user best practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/root-user-best-practices.html)
- [AWS: Configure the CLI with IAM Identity Center](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html)
- [AWS Budgets user guide](https://docs.aws.amazon.com/cost-management/latest/userguide/budgets-managing-costs.html)

Next: [Day 2: IAM](../day-02-iam-deep-dive/README.md)
