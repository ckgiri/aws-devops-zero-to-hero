# Day 21 Interview Questions: RDS

<details>
<summary>1. Multi-AZ or read replica?</summary>

Multi-AZ is for availability: a synchronous standby that takes over automatically and serves no reads (except Multi-AZ DB clusters). A read replica is for read scaling or disaster recovery: asynchronous, readable, and promoted manually.

</details>

<details>
<summary>2. What happens during a Multi-AZ failover?</summary>

RDS promotes the standby and points the endpoint DNS name to it. Applications see 60 to 120 seconds of errors and must reconnect, so connection retry logic matters.

</details>

<details>
<summary>3. Someone deleted rows an hour ago. How do you recover?</summary>

Point-in-time restore to a new instance at a time before the delete, then copy the rows back or switch the application to the new instance.

</details>

<details>
<summary>4. How do you encrypt an existing unencrypted RDS instance?</summary>

You cannot turn it on in place. Snapshot, copy the snapshot with encryption enabled, and restore a new instance from the encrypted copy.

</details>

<details>
<summary>5. Lambda functions exhaust database connections. What do you do?</summary>

Put RDS Proxy in front of the database. It pools and reuses connections, and it also speeds up failover.

</details>

<details>
<summary>6. RDS or Aurora?</summary>

Aurora has storage replicated six ways across three zones, faster failover, up to 15 low-lag replicas and Serverless v2. RDS is simpler and cheaper for small or predictable workloads.

</details>
