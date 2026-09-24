# Day 16 Interview Questions: CodePipeline

<details>
<summary>1. How do stages share files?</summary>

Each action writes output artifacts to the pipeline's S3 artifact bucket. Later actions name them as input artifacts.

</details>

<details>
<summary>2. What is the difference between V1 and V2 pipelines?</summary>

V2 adds Git triggers with branch, tag and file path filters, pipeline variables and execution modes. V1 charges per active pipeline; V2 charges per action minute.

</details>

<details>
<summary>3. Two developers push within a minute. What happens?</summary>

It depends on the execution mode. `SUPERSEDED` lets the newer change replace the older one at a stage. `QUEUED` runs them in order. `PARALLEL` runs them independently.

</details>

<details>
<summary>4. How do you deploy to another AWS account from a pipeline?</summary>

Give the action a `RoleArn` in the target account that trusts the pipeline account. Encrypt the artifact bucket with a customer-managed KMS key that the target role can use.

</details>

<details>
<summary>5. Why put a manual approval before production?</summary>

It gives a person a chance to check test results, change windows or release notes. Teams with strong automated tests often replace it with alarms and automatic rollback.

</details>

<details>
<summary>6. CodePipeline or GitHub Actions?</summary>

GitHub Actions keeps CI/CD next to the code and has a large marketplace. CodePipeline keeps everything in AWS, uses IAM roles directly and fits multi-account setups governed in AWS.

</details>
