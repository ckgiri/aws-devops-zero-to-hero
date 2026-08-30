# Day 12 Interview Questions

<details>
<summary>1. What is Terraform state and why does it matter?</summary>

A file that maps resources in your code to real objects (IDs, attributes, dependencies). Terraform uses it to calculate plans. Lost state means Terraform no longer knows what it manages; corrupted or concurrent writes can cause duplicate or destroyed resources. It can also contain secrets, so it must be encrypted and access-controlled.

</details>

<details>
<summary>2. How do you store state for a team on AWS?</summary>

An S3 backend with versioning, encryption, blocked public access and tight IAM, plus locking. Terraform 1.10+ supports S3 native locking with `use_lockfile = true`; older setups use a DynamoDB table for locks.

</details>

<details>
<summary>3. A resource was created by hand. How do you bring it under Terraform?</summary>

Write the resource block, then add an `import` block (Terraform 1.5+) with the resource address and ID, and run plan. The plan should show no changes once the code matches reality. `terraform plan -generate-config-out` can draft the code.

</details>

<details>
<summary>4. What does -/+ mean in a plan, and how do you avoid surprises?</summary>

The resource will be destroyed and recreated, usually because an argument that cannot be changed in place was modified. Avoid surprises by reading every plan, using `lifecycle { prevent_destroy = true }` on critical resources, `create_before_destroy` where downtime matters, and `moved` blocks when renaming.

</details>

<details>
<summary>5. count or for_each?</summary>

`count` creates numbered copies; removing one from the middle shifts indexes and can recreate others. `for_each` keys instances by map key or set value, so adding or removing one item affects only that item. Prefer `for_each` for collections that change.

</details>

<details>
<summary>6. How do you manage dev and prod with Terraform?</summary>

Common patterns: separate directories (or separate root modules) per environment that call the same modules with different variables and separate state; or one configuration with per-environment backend keys and tfvars. Separate AWS accounts per environment add a strong safety boundary. Workspaces suit short-lived copies more than long-lived environments.

</details>
