# Day 26 Interview Questions: ECS and Fargate

<details>
<summary>1. What is the difference between the task execution role and the task role?</summary>

The execution role is used by the ECS agent to pull images, fetch secrets and write logs. The task role is assumed by your application code to call AWS services.

</details>

<details>
<summary>2. Fargate or EC2 launch type?</summary>

Fargate removes host management and suits most services and spiky workloads. EC2 is cheaper at steady high utilization and needed for GPUs, special instance types or host-level access.

</details>

<details>
<summary>3. How does an ECS rolling deployment avoid downtime?</summary>

With minimum healthy 100% and maximum 200%, ECS starts new tasks first, waits for load balancer health checks, then drains and stops old tasks.

</details>

<details>
<summary>4. A deployment keeps failing and restarting tasks. How do you stop the damage?</summary>

Enable the deployment circuit breaker with rollback. It detects tasks that fail to reach steady state and returns to the last completed deployment.

</details>

<details>
<summary>5. ECS or EKS?</summary>

ECS is simpler, has no control plane fee and integrates deeply with AWS. EKS gives standard Kubernetes APIs, a large ecosystem and portability, at the cost of more operational work.

</details>

<details>
<summary>6. Why does the target group use target type `ip`?</summary>

With `awsvpc` networking, each Fargate task has its own IP address and no instance to register, so the load balancer targets task IPs directly.

</details>
