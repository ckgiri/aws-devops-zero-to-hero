# 10 Scenario Questions, Answered Step by Step

Interviewers care about how you think. Answer in this order: clarify, check the obvious, narrow down, fix, prevent.

<details>
<summary>1. The website returns 502 errors after a deployment.</summary>

1. Check whether targets in the ALB target group are healthy.
2. Read ECS service events or Auto Scaling activity: are new tasks or instances failing health checks?
3. Read application logs for startup errors (missing secret, wrong port).
4. Roll back to the last good version to restore service first.
5. Prevent: health check on a real endpoint, circuit breaker with rollback, alarm on 5xx.

</details>

<details>
<summary>2. An EC2 instance in a private subnet cannot download packages.</summary>

1. Route table of the subnet: is there a route to a NAT gateway?
2. Is the NAT gateway in a public subnet with a route to an internet gateway?
3. Security group egress and NACL rules (including ephemeral ports for return traffic).
4. DNS resolution enabled in the VPC.
5. Alternative: VPC endpoints or a package mirror if outbound internet is not allowed.

</details>

<details>
<summary>3. The AWS bill jumped from $200 to $2,000.</summary>

1. Cost Explorer by service, then Region and usage type.
2. Common causes: NAT data processing, forgotten instances or GPUs, logs without retention, cross-AZ or internet data transfer.
3. CloudTrail: who created the resource and when.
4. Stop or delete, then check whether credentials leaked (GuardDuty).
5. Prevent: budgets and anomaly detection, tags, SCPs on instance types and Regions.

</details>

<details>
<summary>4. Terraform apply failed halfway.</summary>

1. Read the error; state already records resources that were created.
2. Fix the cause (permissions, quota, naming conflict) and run plan again.
3. If the state is locked by the failed run, confirm nothing else runs, then `terraform force-unlock`.
4. Never edit state by hand; use `terraform import` or `state rm` deliberately.

</details>

<details>
<summary>5. A Lambda function times out when it calls RDS.</summary>

1. Is the function in the VPC with subnets and a security group the database allows?
2. Connection exhaustion: many concurrent functions opening connections. Use RDS Proxy.
3. Slow queries: check Performance Insights.
4. If it also calls the internet or AWS APIs, it needs NAT or VPC endpoints.

</details>

<details>
<summary>6. Design CI/CD for 20 microservices.</summary>

1. One repository or many: shared workflow templates either way.
2. Each service: test, build image, scan, push to ECR with the commit tag.
3. Deploy with GitOps or pipelines per environment: dev automatic, production after approval.
4. OIDC roles per repository and environment; no stored keys.
5. Observability: deployment markers on dashboards, alarm-based rollback.

</details>

<details>
<summary>7. Someone made an S3 bucket public by mistake.</summary>

1. Turn on Block Public Access for the bucket now.
2. Check S3 server access logs or CloudTrail data events for downloads during exposure.
3. Find who changed it in CloudTrail.
4. Prevent: account-level Block Public Access, SCP denying changes to it, Config rule with auto remediation.

</details>

<details>
<summary>8. Pods are restarting in a loop on EKS.</summary>

1. `kubectl describe pod` for reason: OOMKilled, failed liveness probe, crash.
2. `kubectl logs --previous` for the crash output.
3. OOMKilled: raise the memory limit or fix the leak. Liveness failing: probe too strict or app too slow to start; add a startup probe.

</details>

<details>
<summary>9. Make a single-server app highly available.</summary>

1. Move state out of the server: database to RDS Multi-AZ, files to S3, sessions to a shared store.
2. Bake an AMI or container image.
3. Run at least two copies across AZs behind an ALB with health checks.
4. Auto Scaling or an ECS service to replace failures; test by killing one.

</details>

<details>
<summary>10. Secrets were found in a Git repository history.</summary>

1. Rotate the secrets immediately; history rewriting is not enough.
2. Check CloudTrail or the provider's logs for use of the leaked secret.
3. Remove from history if required, and force everyone to re-clone.
4. Prevent: secret scanning in CI and push protection, secrets in Secrets Manager.

</details>
