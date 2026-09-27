# Day 17 Interview Questions: GitHub Actions and Terraform

<details>
<summary>1. Why use separate roles for plan and apply?</summary>

Plan runs on every pull request, including untrusted branches, so it gets read-only access. Apply changes real resources, so its role is trusted only from a protected environment after review.

</details>

<details>
<summary>2. How do you make sure the applied change is the one reviewers saw?</summary>

Save the plan file as a build artifact and run `terraform apply tfplan`. If the state changed in between, Terraform refuses the stale plan.

</details>

<details>
<summary>3. Two merges land one minute apart. How do you avoid state conflicts?</summary>

State locking (`use_lockfile` in S3) blocks a second writer. A workflow `concurrency` group also queues runs so they do not fail on the lock.

</details>

<details>
<summary>4. How do you stop someone editing the workflow to apply from a feature branch?</summary>

The apply role trusts only the `production` environment `sub`. The environment allows deployments only from `main` and needs a reviewer, so a modified workflow on a branch cannot assume the role.

</details>

<details>
<summary>5. What checks belong in the plan job?</summary>

`terraform fmt -check`, `terraform validate`, a linter such as tflint, a security scanner such as checkov or trivy, and the plan itself posted for review.

</details>
