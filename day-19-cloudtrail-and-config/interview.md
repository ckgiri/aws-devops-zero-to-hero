# Day 19 Interview Questions: CloudTrail and AWS Config

<details>
<summary>1. CloudTrail or Config: which answers which question?</summary>

CloudTrail answers who made which API call, when and from where. Config answers what a resource's configuration was at a point in time and whether it complies with rules.

</details>

<details>
<summary>2. An EC2 instance was terminated. How do you find who did it?</summary>

Search CloudTrail for `TerminateInstances` in that Region, in event history for the last 90 days or in the trail's S3 logs with Athena for older events. The event shows the identity ARN, source IP and time.

</details>

<details>
<summary>3. How do you prove logs were not tampered with?</summary>

Enable log file validation and run `aws cloudtrail validate-logs`. For stronger protection, store logs in a separate account with S3 Object Lock.

</details>

<details>
<summary>4. What are data events, and why are they off by default?</summary>

They record object-level and function-level calls such as S3 `GetObject` and Lambda `Invoke`. They can be very high volume and are charged per event, so enable them only for sensitive buckets or functions.

</details>

<details>
<summary>5. How would you enforce "no public S3 buckets" across 50 accounts?</summary>

Turn on S3 Block Public Access at the account level, add an SCP that denies changing it, and deploy a Config rule through Organizations with automatic remediation and an aggregator for reporting.

</details>
