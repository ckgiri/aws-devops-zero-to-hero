# Day 1 Interview Questions

<details>
<summary>1. What is DevOps, in two sentences?</summary>

DevOps is a way of working where the people who build software also deploy and run it, sharing responsibility for how it behaves in production. It relies on automation (CI/CD, infrastructure as code, monitoring) so changes ship often, small and safely.

</details>

<details>
<summary>2. What is the difference between continuous delivery and continuous deployment?</summary>

With continuous delivery, every change that passes the pipeline is ready to release, but a person decides when. With continuous deployment, every change that passes is released automatically, with no manual step.

</details>

<details>
<summary>3. Why should you not use the AWS root user day to day?</summary>

Root has unlimited power and cannot be restricted by IAM policies. If its password or keys leak, the attacker controls everything, including billing and account closure. Use it only for the few tasks that require it, protected by MFA.

</details>

<details>
<summary>4. Why are access keys risky, and what do you use instead?</summary>

Access keys never expire on their own. Once leaked (in Git, a laptop backup, a CI log) they work until someone deletes them. Use IAM Identity Center for people (`aws sso login`), IAM roles for AWS workloads, and OIDC federation for CI systems. All of these give credentials that expire within hours.

</details>

<details>
<summary>5. Does an AWS budget stop spending when the limit is reached?</summary>

No. A budget sends alerts. To stop spending you need budget actions (for example applying a deny policy or stopping instances) or your own automation.

</details>

<details>
<summary>6. A new engineer joins. How do you give them AWS access?</summary>

Add them to a group in IAM Identity Center (or the company identity provider connected to it), and assign that group a permission set on the accounts they need. They sign in with MFA and get short-lived credentials. No IAM user, no access key. When they leave, removing them from the identity provider removes all access.

</details>
