# Day 15 Interview Questions: CodeDeploy

<details>
<summary>1. List the main EC2 lifecycle hooks in order.</summary>

`ApplicationStop`, `DownloadBundle`, `BeforeInstall`, `Install`, `AfterInstall`, `ApplicationStart`, `ValidateService`. With a load balancer, `BeforeBlockTraffic`, `BlockTraffic`, `AfterBlockTraffic` come first and `BeforeAllowTraffic`, `AllowTraffic`, `AfterAllowTraffic` come last.

</details>

<details>
<summary>2. In-place or blue/green?</summary>

In-place updates existing servers and costs nothing extra, but capacity drops during the update. Blue/green starts a new fleet, shifts traffic, and keeps the old fleet for a fast rollback.

</details>

<details>
<summary>3. A deployment hangs with no instances. Why?</summary>

The deployment group found no hosts or the agent is not reporting. Check the tag filter, the agent status and that the instance can reach the CodeDeploy and S3 endpoints.

</details>

<details>
<summary>4. How does automatic rollback work?</summary>

When a deployment fails, or a linked CloudWatch alarm fires, CodeDeploy starts a new deployment of the last successful revision. The rollback has its own deployment ID.

</details>

<details>
<summary>5. Why does `ValidateService` matter?</summary>

It is the only hook that proves the app works after the change. Without it a deployment can succeed while the app returns errors.

</details>
