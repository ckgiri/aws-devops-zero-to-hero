# Day 30 Interview Questions: Your Capstone

<details>
<summary>1. Walk me through your architecture.</summary>

Start at the user and follow a request: CloudFront and ALB, ECS tasks in private subnets, RDS, the queue and worker. Then cover delivery (pipeline, OIDC, Terraform) and operations (alarms, audit, cost). Draw it while you talk.

</details>

<details>
<summary>2. What happens if an Availability Zone fails?</summary>

The ALB stops routing to that zone, ECS starts tasks in the healthy zone, and a Multi-AZ database fails over in about a minute. State lives in RDS and S3, so no data is lost on the app tier.

</details>

<details>
<summary>3. How would you handle 10 times the traffic?</summary>

Raise service and scaling limits, add read replicas or caching for the database, cache more at CloudFront, and load test to find the next bottleneck. Watch connection counts and queue depth.

</details>

<details>
<summary>4. What would you improve with more time?</summary>

Typical honest answers: blue/green with test traffic, WAF, multi-account setup with Organizations, automated restore tests, and SLOs with error budgets.

</details>

<details>
<summary>5. What was the hardest problem you hit?</summary>

Pick a real one from your runbook incident notes. Describe the symptom, how you narrowed it down, the root cause, the fix and what you changed to prevent it.

</details>

<details>
<summary>6. How did you keep it secure?</summary>

No long-lived keys (Identity Center and OIDC), least-privilege roles per component, private subnets for app and data, encryption with KMS, secrets in Secrets Manager, and CloudTrail, Config and GuardDuty for audit and detection.

</details>
