# Day 2 Interview Questions

<details>
<summary>1. Explain how IAM decides whether a request is allowed.</summary>

Everything starts denied. AWS collects all applicable policies: SCPs, permissions boundaries, session policies, identity-based and resource-based policies. An explicit Deny anywhere wins. Otherwise there must be an Allow, and the SCPs and boundary must also permit the action.

</details>

<details>
<summary>2. What is the difference between an IAM role and an IAM user?</summary>

A user is a long-term identity with a password and optional access keys. A role has no long-term credentials; principals assume it and get temporary credentials. Roles are used by services, workloads, CI systems and people from other accounts or identity providers.

</details>

<details>
<summary>3. What is a trust policy?</summary>

The resource-based policy on a role that says who may assume it, for example the EC2 service, another account, or a GitHub OIDC identity with a condition on the repository name.

</details>

<details>
<summary>4. A user has s3:GetObject on arn:aws:s3:::reports but gets Access Denied. Why?</summary>

`GetObject` acts on objects, so the resource must be `arn:aws:s3:::reports/*`. The bucket ARN only matches bucket-level actions such as `ListBucket`.

</details>

<details>
<summary>5. What is a permissions boundary, and when do you use one?</summary>

A managed policy that sets the maximum permissions an identity can have. The effective permissions are the overlap of the boundary and the identity's policies. Use it when you let developers create roles: the boundary stops them creating a role stronger than they are allowed.

</details>

<details>
<summary>6. How do you reduce an over-permissive policy without breaking an app?</summary>

Look at what the role actually uses. IAM Access Analyzer can generate a policy from CloudTrail activity, and last-accessed information shows unused services. Replace the broad policy with the generated one, test in a non-production account, and keep CloudTrail watching for Access Denied errors after the change.

</details>

<details>
<summary>7. What does an SCP do, and does it grant permissions?</summary>

A service control policy sets the maximum permissions for accounts in an AWS Organizations unit. It never grants anything by itself; identities still need Allow policies. SCPs do not affect the management account.

</details>
