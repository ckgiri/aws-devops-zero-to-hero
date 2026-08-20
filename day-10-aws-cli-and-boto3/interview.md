# Day 10 Interview Questions

<details>
<summary>1. In what order does the AWS SDK look for credentials?</summary>

Roughly: explicit parameters in code, environment variables, the shared config and credentials files (including SSO and assume-role profiles), container credentials (ECS task role), then the EC2 instance profile through IMDS. The first source found wins.

</details>

<details>
<summary>2. --query versus --filters?</summary>

`--filters` is sent to the API, so AWS returns only matching items. `--query` runs JMESPath on your machine after the full response arrives. Use filters for large result sets, query for shaping output.

</details>

<details>
<summary>3. Your script gets ThrottlingException under load. What do you do?</summary>

Use the SDK's retry modes (`adaptive` or `standard`) with more attempts, add exponential backoff with jitter, reduce concurrency, cache results, and request a quota increase if the limit is genuinely too low.

</details>

<details>
<summary>4. How would you safely write a script that deletes resources?</summary>

Default to dry run and print what would change; require an explicit flag to act; select by tags, not name patterns alone; log every action; and test in a sandbox account. Use EC2 `DryRun` to check permissions first.

</details>

<details>
<summary>5. What is a waiter?</summary>

A helper that polls a describe call until a resource reaches a state (for example `instance_running` or `bucket_exists`) or times out. It replaces hand-written sleep loops.

</details>
