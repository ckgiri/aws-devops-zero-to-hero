# Day 7 Interview Questions

<details>
<summary>1. Alias record versus CNAME?</summary>

A CNAME maps a name to another name and cannot be used at the zone apex (`example.com`). An alias is a Route 53 feature that maps a name, including the apex, directly to an AWS resource (ALB, CloudFront, S3 website, another record). Alias queries to AWS resources are free, and the target's IP changes are followed automatically.

</details>

<details>
<summary>2. How would you send 5% of users to a new version using DNS?</summary>

Weighted records with the same name: weight 95 for the old target, 5 for the new. Keep TTLs short. DNS-based splitting is coarse because resolvers cache answers; for precise canaries use weighted target groups on an ALB or a service mesh.

</details>

<details>
<summary>3. What is a private hosted zone?</summary>

A zone that answers only for queries from the VPCs associated with it, through the Route 53 Resolver. Used for internal service names. The same name can exist publicly and privately (split-horizon DNS).

</details>

<details>
<summary>4. How does Route 53 failover work?</summary>

You create a primary and a secondary record with failover routing and attach a health check to the primary. While the health check passes, Route 53 returns the primary; when it fails, it returns the secondary. Recovery time depends on health check intervals and record TTLs.

</details>

<details>
<summary>5. You changed a record but users still reach the old server. Why?</summary>

Resolvers and clients cache the old answer until its TTL expires; some clients cache longer than they should. Lower TTLs before planned changes and keep the old server running until traffic drains.

</details>

<details>
<summary>6. On-premises servers must resolve names in a private hosted zone. How?</summary>

Create a Route 53 Resolver inbound endpoint in the VPC and point the on-premises DNS servers' conditional forwarders at it. For the reverse direction, use an outbound endpoint with forwarding rules.

</details>
