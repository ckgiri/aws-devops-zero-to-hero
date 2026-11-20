# Day 29 Interview Questions: Cost, Well-Architected and GuardDuty

<details>
<summary>1. The AWS bill doubled this month. How do you investigate?</summary>

Open Cost Explorer grouped by service, then by Region, usage type and tag to find what grew. Check CloudTrail for who created it, then fix and add a budget or anomaly alert so it is caught earlier.

</details>

<details>
<summary>2. Name five quick cost wins.</summary>

Delete unattached volumes and old snapshots, release idle Elastic IPs, move gp2 to gp3, set log retention, right-size or schedule non-production instances, and remove unused NAT gateways or load balancers.

</details>

<details>
<summary>3. Savings Plans, Reserved Instances or Spot?</summary>

Savings Plans cover steady compute flexibly across instance types and services. Reserved Instances fit fixed resources such as RDS. Spot suits interruption-tolerant work such as batch, CI runners and stateless workers.

</details>

<details>
<summary>4. What are the six Well-Architected pillars?</summary>

Operational excellence, security, reliability, performance efficiency, cost optimization and sustainability.

</details>

<details>
<summary>5. What does GuardDuty analyze, and does it block attacks?</summary>

It analyzes CloudTrail events, VPC flow logs, DNS logs and optional sources such as S3 data events, EKS audit logs and runtime monitoring. It only detects. You respond with EventBridge rules, Lambda or Security Hub automation.

</details>

<details>
<summary>6. How do you stop a developer account from running up a large bill?</summary>

Budgets with alerts and budget actions, SCPs that deny expensive instance types or unused Regions, required tags, and scheduled shutdown of non-production resources.

</details>
