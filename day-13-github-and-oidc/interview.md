# Day 13 Interview Questions: GitHub and OIDC

<details>
<summary>1. Why is OIDC better than storing access keys in CI secrets?</summary>

OIDC credentials last one hour and are issued per job. Nothing long-lived is stored, so nothing can leak from secrets, logs or forks. The trust policy also limits which repository and branch can assume the role.

</details>

<details>
<summary>2. Which token claims should a GitHub trust policy check?</summary>

`aud` must equal `sts.amazonaws.com`. `sub` must match the exact repository plus a branch, tag, pull request or environment, for example `repo:acme/app:ref:refs/heads/main`.

</details>

<details>
<summary>3. A workflow fails with "Credentials could not be loaded". What is the first thing to check?</summary>

The workflow or job needs `permissions: id-token: write`. Without it GitHub does not issue the OIDC token.

</details>

<details>
<summary>4. How do you let pull requests run `terraform plan` but only `main` run `apply`?</summary>

Create two roles. The plan role is read-only and trusts `repo:<owner>/<repo>:pull_request`. The apply role has write access and trusts only `ref:refs/heads/main` or a protected environment.

</details>

<details>
<summary>5. What does branch protection add to this setup?</summary>

It forces changes onto `main` through reviewed pull requests with passing checks. Since only `main` can assume the deploy role, every AWS change has a review behind it.

</details>

<details>
<summary>6. Where do you see who assumed the role?</summary>

CloudTrail logs an `AssumeRoleWithWebIdentity` event with the token subject, so you can trace an AWS change to a repository and branch.

</details>
