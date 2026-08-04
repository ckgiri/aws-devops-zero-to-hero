# Day 6 Interview Questions

<details>
<summary>1. Security group or NACL: which is stateful?</summary>

Security groups are stateful: return traffic for an allowed connection is allowed automatically. NACLs are stateless: you must allow the return traffic, usually ephemeral ports 1024 to 65535.

</details>

<details>
<summary>2. Can a security group deny a specific IP?</summary>

No. Security groups only have allow rules. Use a NACL deny rule, AWS WAF on the load balancer, or Network Firewall.

</details>

<details>
<summary>3. Why reference security groups instead of CIDR ranges between tiers?</summary>

Instance IPs change as Auto Scaling replaces instances. A group reference matches any interface in that group, so rules stay correct without updates, and they express intent: "app servers may reach the database".

</details>

<details>
<summary>4. An app cannot reach its database. How do you troubleshoot?</summary>

Check in order: DNS resolves to the right private IP; the database security group allows the port from the app's security group; NACLs on both subnets allow the port and the ephemeral return range; route tables connect the subnets (normally the local route); the database is listening. Flow logs show REJECT entries, and Reachability Analyzer can test the path without traffic.

</details>

<details>
<summary>5. What do VPC Flow Logs not capture?</summary>

Packet contents, DNS queries to the Amazon DNS resolver, instance metadata traffic, DHCP, traffic to the reserved VPC router address, and Windows license activation traffic, among others. Use Traffic Mirroring for packet contents and Route 53 Resolver query logs for DNS.

</details>
