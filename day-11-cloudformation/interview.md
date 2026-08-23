# Day 11 Interview Questions

<details>
<summary>1. What is a change set and why use one?</summary>

A preview of what a stack update will do: which resources are added, modified or removed, and whether a modification replaces the resource. It lets you catch destructive replacements (for example a database) before executing.

</details>

<details>
<summary>2. A stack is stuck in UPDATE_ROLLBACK_FAILED. What now?</summary>

Read the stack events to find the resource that could not roll back, fix the underlying cause (for example a resource deleted by hand, or a missing permission), then run `continue-update-rollback`, optionally skipping resources that cannot be restored.

</details>

<details>
<summary>3. How do you protect a production database in a stack?</summary>

`DeletionPolicy: Snapshot` (or `Retain`) and `UpdateReplacePolicy` on the resource, a stack policy that denies `Update:Replace` and `Update:Delete` on it, and termination protection on the stack.

</details>

<details>
<summary>4. What is drift, and does CloudFormation fix it automatically?</summary>

Drift is when real resources differ from the template because of changes made outside CloudFormation. Drift detection reports it; it does not fix it. You update the template or redeploy, or import the change.

</details>

<details>
<summary>5. CloudFormation or Terraform?</summary>

CloudFormation is AWS-native, has no state file to manage, supports new AWS features through the registry, and integrates with StackSets and Service Catalog. Terraform covers many providers (AWS, GitHub, Datadog, Cloudflare), has a large module ecosystem and a plan output many teams prefer, but you must store and lock state. Teams often choose based on whether they are AWS-only and on existing skills.

</details>

<details>
<summary>6. How do you pass values between stacks?</summary>

Export an output in one stack and use `Fn::ImportValue` in another, or use nested stacks, or store values in SSM Parameter Store. Exports create hard dependencies: the exporting stack cannot change the value while another stack imports it.

</details>
