# Day 28 Interview Questions: Secrets and KMS

<details>
<summary>1. Secrets Manager or Parameter Store?</summary>

Secrets Manager for credentials that need automatic rotation, cross-Region replication or cross-account sharing. Parameter Store for configuration and simple secrets at low or no cost.

</details>

<details>
<summary>2. What is envelope encryption and why is it used?</summary>

Data is encrypted locally with a data key, and only the data key is encrypted by KMS. It avoids sending large data to KMS (4 KB limit), is faster, and limits KMS calls.

</details>

<details>
<summary>3. A developer committed an access key to a public repository. What do you do?</summary>

Deactivate and delete the key immediately, check CloudTrail for its use, remove any resources it created, rotate related secrets, and replace long-lived keys with roles or OIDC. Removing the commit is not enough; bots scan GitHub within minutes.

</details>

<details>
<summary>4. How do you stop a role from decrypting data outside your app?</summary>

Use the key policy and IAM conditions such as `kms:ViaService` and encryption context, so decryption works only through approved services or for specific resources.

</details>

<details>
<summary>5. What happens when a KMS key is deleted?</summary>

Everything encrypted with it becomes unreadable for good. That is why deletion has a 7 to 30 day waiting period and why disabling a key is the safer first step.

</details>

<details>
<summary>6. How should an ECS task receive a database password?</summary>

Reference the secret ARN in the task definition `secrets` field. The execution role fetches it at start and injects it as an environment variable, so it never appears in the task definition.

</details>
