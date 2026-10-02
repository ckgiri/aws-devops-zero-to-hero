# Day 18 Interview Questions: CloudWatch

<details>
<summary>1. Why is EC2 memory usage not in CloudWatch by default?</summary>

AWS sees the instance from the hypervisor, which shows CPU and network but not memory use inside the OS. The CloudWatch agent reads it from the OS and publishes it as a custom metric.

</details>

<details>
<summary>2. An alarm stays in INSUFFICIENT_DATA. What do you check?</summary>

That the namespace, metric name and every dimension match the published metric exactly, that the period is not shorter than the publishing interval, and that data is actually arriving.

</details>

<details>
<summary>3. How do you turn errors in logs into an alarm?</summary>

Create a metric filter on the log group that matches the error lines, publish a count metric, and put an alarm on that metric.

</details>

<details>
<summary>4. How do you reduce CloudWatch Logs cost?</summary>

Set retention on every log group, drop debug logs at the source, use the Infrequent Access log class for logs you rarely query, and export old logs to S3.

</details>

<details>
<summary>5. What does TreatMissingData do and when should it be `notBreaching`?</summary>

It defines how gaps count. Use `notBreaching` for metrics that only appear when something happens, such as error counts. Use `breaching` when missing data means the source is down.

</details>

<details>
<summary>6. What is a composite alarm?</summary>

An alarm whose state is a rule over other alarms, for example high CPU AND high latency. It reduces noise by alerting only when the combination matters.

</details>
