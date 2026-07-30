# Day 5 Interview Questions

<details>
<summary>1. What makes a subnet public?</summary>

Its route table has a route for `0.0.0.0/0` (or `::/0`) to an internet gateway. Instances also need a public IP to be reachable from the internet.

</details>

<details>
<summary>2. How does a private instance download updates?</summary>

Through a NAT gateway in a public subnet, through VPC endpoints for AWS services (S3 gateway endpoint, interface endpoints for others), or through a proxy. Many teams avoid internet access entirely by baking packages into the AMI.

</details>

<details>
<summary>3. Why should a NAT gateway be deployed per availability zone?</summary>

A NAT gateway lives in one zone. If private subnets in other zones route through it and that zone fails, they lose outbound access. Per-zone NAT also avoids cross-zone data transfer charges.

</details>

<details>
<summary>4. How many usable IPs are in a /24 subnet on AWS?</summary>

251. AWS reserves the network address, the VPC router (+1), the DNS server (+2), one for future use (+3) and the broadcast address.

</details>

<details>
<summary>5. Gateway endpoint versus interface endpoint?</summary>

Gateway endpoints exist only for S3 and DynamoDB, add a route to the route table, and are free. Interface endpoints (PrivateLink) put an ENI with a private IP in your subnet, work for many services, and are billed per hour and per GB.

</details>

<details>
<summary>6. Two VPCs with the same CIDR need to talk. What are your options?</summary>

Peering and Transit Gateway routing do not work with overlapping CIDRs. Options: re-address one VPC, expose specific services through PrivateLink (endpoint services), or use a private NAT gateway to translate addresses. The lesson: plan non-overlapping CIDRs from the start.

</details>
