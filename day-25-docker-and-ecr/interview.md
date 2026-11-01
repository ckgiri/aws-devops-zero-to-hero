# Day 25 Interview Questions: Docker and ECR

<details>
<summary>1. How do you make a Docker image smaller?</summary>

Use a slim or distroless base, multi-stage builds, install only runtime dependencies, clean package caches in the same layer, and exclude files with `.dockerignore`.

</details>

<details>
<summary>2. Why should containers not run as root?</summary>

If the app is exploited, the attacker gets root inside the container, which makes escapes and host damage more likely. A non-root user limits that. Many Kubernetes policies reject root containers.

</details>

<details>
<summary>3. What is the difference between CMD and ENTRYPOINT?</summary>

`ENTRYPOINT` sets the executable. `CMD` sets default arguments, or the default command if there is no entrypoint. Arguments to `docker run` replace `CMD`.

</details>

<details>
<summary>4. Why use immutable tags or digests instead of `latest`?</summary>

`latest` can point to different images over time, so two servers may run different code. Immutable tags and digests make deployments repeatable and rollbacks exact.

</details>

<details>
<summary>5. How does CI authenticate to ECR without keys?</summary>

GitHub Actions assumes an IAM role with OIDC, then `amazon-ecr-login` gets a temporary registry token with `ecr:GetAuthorizationToken`.

</details>

<details>
<summary>6. How do you handle vulnerabilities found in an image?</summary>

Rebuild on a patched base image, upgrade the affected packages, and block deployment of images with critical findings in CI. Enhanced scanning rescans images when new CVEs are published.

</details>
