# Day 20 Interview Questions: Load Balancing and Auto Scaling

<details>
<summary>1. ALB, NLB or Gateway Load Balancer?</summary>

ALB for HTTP and HTTPS with path or host routing. NLB for TCP or UDP, static IPs and millions of requests per second. Gateway Load Balancer for inserting third-party firewalls or inspection appliances.

</details>

<details>
<summary>2. Targets are unhealthy but the app works when you test it on the instance. Why?</summary>

Usually the instance security group does not allow traffic from the ALB security group, or the health check path, port or expected status code is wrong.

</details>

<details>
<summary>3. Compare target tracking, step scaling and scheduled scaling.</summary>

Target tracking holds a metric near a target. Step scaling adds or removes set amounts at alarm thresholds. Scheduled scaling changes capacity at known times, such as business hours. Predictive scaling forecasts daily patterns.

</details>

<details>
<summary>4. How do you deploy a new AMI to an Auto Scaling group without downtime?</summary>

Create a new launch template version and start an instance refresh with a minimum healthy percentage. Blue/green with a second group and target group is another option.

</details>

<details>
<summary>5. What is connection draining?</summary>

The deregistration delay. The load balancer stops sending new requests to a target leaving the group but lets in-flight requests finish, up to the configured time.

</details>

<details>
<summary>6. Why use health check type ELB on the group?</summary>

With the default EC2 type, the group replaces only instances that fail hardware checks. With ELB, it also replaces instances whose application stops answering the health check.

</details>
