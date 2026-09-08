# Day 14 Interview Questions: CodeBuild

<details>
<summary>1. What are the phases of a buildspec, and what happens if one fails?</summary>

`install`, `pre_build`, `build` and `post_build`. A failure in `install` or `pre_build` stops the build. A failure in `build` still runs `post_build`, and the build is marked failed.

</details>

<details>
<summary>2. How do you pass a secret to a build safely?</summary>

Reference it in the `env` block as `parameter-store` or `secrets-manager`. CodeBuild fetches it at runtime with the service role and masks it in logs.

</details>

<details>
<summary>3. Builds are slow because dependencies download every time. What do you do?</summary>

Turn on caching: local cache for Docker layers and source, or an S3 cache for paths such as the pip or npm directory listed in `cache.paths`.

</details>

<details>
<summary>4. How does CodeBuild reach a private RDS database for integration tests?</summary>

Configure the project with a VPC, private subnets and a security group. The database security group must allow the build security group.

</details>

<details>
<summary>5. CodeBuild or GitHub Actions?</summary>

GitHub Actions is simpler when code lives on GitHub. CodeBuild fits when builds need VPC access, IAM roles without OIDC setup, or must stay inside AWS for compliance.

</details>
