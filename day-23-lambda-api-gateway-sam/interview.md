# Day 23 Interview Questions: Lambda, API Gateway and SAM

<details>
<summary>1. What is a cold start and how do you reduce it?</summary>

The delay when Lambda creates a new execution environment and runs your initialization code. Reduce it with smaller packages, lazy imports, more memory (more CPU), SnapStart, or provisioned concurrency for critical paths.

</details>

<details>
<summary>2. Why create SDK clients outside the handler?</summary>

Code outside the handler runs once per environment and is reused by warm invocations, which saves connection setup on every request.

</details>

<details>
<summary>3. When is Lambda the wrong choice?</summary>

Jobs longer than 15 minutes, steady high load where containers are cheaper, workloads needing GPUs or special hardware, and apps needing long-lived connections.

</details>

<details>
<summary>4. HTTP API or REST API?</summary>

HTTP API is about 70% cheaper with lower latency and supports JWT authorizers. REST API is needed for API keys and usage plans, request validation, caching, WAF on the API itself and private endpoints.

</details>

<details>
<summary>5. A downstream database is overwhelmed when traffic spikes. What do you change?</summary>

Set reserved concurrency on the function, put SQS between the API and the processor to smooth load, and use RDS Proxy for relational databases.

</details>

<details>
<summary>6. How do you deploy a new Lambda version safely?</summary>

Publish versions behind an alias and shift traffic gradually with CodeDeploy (`Canary10Percent5Minutes`), with CloudWatch alarms that trigger automatic rollback.

</details>
