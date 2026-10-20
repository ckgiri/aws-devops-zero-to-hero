# Day 13: Git, GitHub and Keyless Access to AWS With OIDC

## Overview

Your code needs a home, and your pipelines need access to AWS. GitHub hosts the code, and OIDC lets GitHub Actions use AWS without storing any secret key. Today you create a protected repository and a role that only your main branch can use. By the end your workflows reach AWS with credentials that expire in an hour.

The classic setup stores an IAM user's access key in CI secrets. Those keys never expire, leak through logs and forks, and are rarely rotated. OIDC removes them completely. It is the default for new AWS pipelines and the foundation for Days 14 to 17.

**Why not CodeCommit?** Older courses teach AWS CodeCommit. In July 2024 AWS closed CodeCommit to new customers; AWS later said it would return CodeCommit to full availability, but almost all teams host code on GitHub, GitLab or Bitbucket. This course uses GitHub, which is what you will meet at work.

## How it works

### Git in five minutes

Git records changes to files as **commits**. Each commit has an author, a message and a pointer to the one before it, so you can see history and go back.

```bash
git switch -c add-health-check    # new branch for your change
# edit files
git add app.py
git commit -m "Add /health endpoint"
git push -u origin add-health-check
```

A **branch** is a separate line of work. You open a **pull request** to merge it into `main`. Teammates review it and automated checks run. **Branch protection** makes the review and checks mandatory, so nobody can push straight to `main`.

### The problem with keys in CI

Pipelines need to call AWS. The old way is to create an IAM user, make an access key and paste it into CI secrets. That key:

- never expires unless someone rotates it,
- can leak through logs, forks, or a compromised third-party action,
- works from anywhere in the world.

Leaked CI keys are one of the most common causes of AWS breaches.

### How OIDC replaces keys

OpenID Connect (OIDC) lets GitHub prove who it is to AWS with a short-lived signed token.

```text
1. Job starts           GitHub Actions job with permission id-token: write
2. Ask GitHub           "give me a token for audience sts.amazonaws.com"
3. GitHub signs         token says: repo:you/app, ref:refs/heads/main
4. Ask AWS              AssumeRoleWithWebIdentity(role, token)
5. AWS checks           signature valid? audience right? repo and branch allowed?
6. AWS answers          credentials that expire in one hour
```

Nothing secret is stored anywhere. The role's **trust policy** does the checking:

```json
"Condition": {
  "StringEquals": {
    "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
    "token.actions.githubusercontent.com:sub": "repo:you/app:ref:refs/heads/main"
  }
}
```

### What the `sub` claim can look like

| Situation | `sub` value |
| --- | --- |
| Push to main | `repo:you/app:ref:refs/heads/main` |
| Pull request | `repo:you/app:pull_request` |
| Tag | `repo:you/app:ref:refs/tags/v1.0.0` |
| Job using an environment | `repo:you/app:environment:production` |

Allow only what each role needs. A deploy role should never trust `repo:you/*` or pull requests.

### Try it: see the token's claims

Add this step to any workflow that has `permissions: id-token: write`:

```yaml
- name: Show OIDC claims
  run: |
    TOKEN=$(curl -s -H "Authorization: bearer $ACTIONS_ID_TOKEN_REQUEST_TOKEN" \
      "$ACTIONS_ID_TOKEN_REQUEST_URL&audience=sts.amazonaws.com" | jq -r .value)
    echo "$TOKEN" | cut -d. -f2 | base64 -d 2>/dev/null | jq '{sub, aud, repository, ref}'
```

The log shows the exact `sub` value AWS will compare. When an assume-role call fails, this tells you why. Remove the step afterwards.

### Key terms

| Term | Plain meaning |
| --- | --- |
| OIDC | OpenID Connect: a standard way for one system to prove an identity to another with signed tokens |
| Identity provider (IdP) | In IAM, the registered trust in GitHub's token issuer |
| `aud` claim | Who the token is for: `sts.amazonaws.com` |
| `sub` claim | Who the token is about: `repo:<owner>/<repo>:ref:refs/heads/main`, or `...:pull_request`, or `...:environment:<name>` |
| `id-token: write` | Workflow permission needed to request the token |
| Branch protection | Rules that stop direct pushes to `main` and require reviews and checks |

### Common beginner mistakes

- Forgetting `permissions: id-token: write`, so no token is issued.
- A typo or wrong case in the repository name inside `sub`.
- Using `StringLike` with `repo:you/*`, which lets every repository deploy.
- Creating a second OIDC provider for the same URL. One per account is enough.

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | Free (IAM and GitHub Actions minutes on public repositories) | A GitHub account, Day 12 |

## What you will build

A GitHub repository whose workflows can call AWS **without any stored secret**. GitHub issues a short-lived OIDC token per job; AWS exchanges it for role credentials only if the token says it comes from your repository and the `main` branch.

```mermaid
sequenceDiagram
    participant W as GitHub Actions job
    participant G as GitHub OIDC provider
    participant S as AWS STS
    participant R as IAM role aws30-github-deploy
    W->>G: Request ID token (aud=sts.amazonaws.com)
    G-->>W: Signed JWT: sub=repo:you/app:ref:refs/heads/main
    W->>S: AssumeRoleWithWebIdentity(token)
    S->>R: Check trust policy conditions on aud and sub
    S-->>W: Credentials valid for 1 hour
```

## Lab

### Step 1: A repository with good Git hygiene

```bash
gh repo create aws30-app --public --clone && cd aws30-app   # or create it on github.com
git switch -c main
echo "# aws30-app" > README.md
git add README.md && git commit -m "Initial commit" && git push -u origin main
```

On GitHub, protect `main`: Settings, Branches (or Rules), add a rule requiring a pull request and passing status checks. From now on, changes go through pull requests.

### Step 2: Create the OIDC trust and role

```bash
cd day-13-github-and-oidc/terraform
terraform init
terraform apply -var="github_repository=<your-user>/aws30-app"
terraform output role_arn
```

[terraform/main.tf](terraform/main.tf) creates the identity provider and a role whose trust policy checks both `aud` and `sub`. The role gets `ReadOnlyAccess` for now.

If the account already has a GitHub OIDC provider, Terraform reports `EntityAlreadyExists`. Import it instead:

```bash
terraform import aws_iam_openid_connect_provider.github \
  arn:aws:iam::<account-id>:oidc-provider/token.actions.githubusercontent.com
```

### Step 3: The workflow

Copy [workflow-examples/aws-whoami.yml](workflow-examples/aws-whoami.yml) to `.github/workflows/aws-whoami.yml` in `aws30-app`, put your role ARN in it, commit through a pull request, and merge.

### Step 4: Prove the guardrail

Open another pull request that adds `pull_request:` as a trigger. The run on the pull request **fails** at "Configure AWS credentials", because its `sub` is `repo:<you>/aws30-app:pull_request`, which the trust policy does not allow. Only merged code on `main` reaches AWS.

## Verify

The workflow log on `main` shows:

```text
arn:aws:sts::<account-id>:assumed-role/aws30-github-deploy/GitHubActions
```

The pull request run shows `Not authorized to perform sts:AssumeRoleWithWebIdentity`.

CloudTrail (Day 19) records an `AssumeRoleWithWebIdentity` event naming your repository.

## Cleanup

Keep the role for Days 14 to 17. At the end of the course:

```bash
cd day-13-github-and-oidc/terraform && terraform destroy -var="github_repository=<your-user>/aws30-app"
```

## Troubleshooting

| Error | Cause |
| --- | --- |
| `Credentials could not be loaded` | Missing `permissions: id-token: write` |
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | `sub` does not match: check owner/repo spelling (case-sensitive), branch, or environment |
| `No OpenIDConnect provider found` | Provider missing in this account, or role ARN from another account |
| Works on `main`, fails on tags | Tags have `sub` `repo:<owner>/<repo>:ref:refs/tags/<tag>`; add it deliberately if needed |

## Production notes

- Never use a wildcard like `repo:<owner>/*` in `sub` for deploy roles. One role per repository and environment.
- Use GitHub **environments** with required reviewers for production, and trust `...:environment:production` instead of a branch.
- Keep separate roles for `plan` (read-only, allowed on pull requests) and `apply` (write, main or environment only).

## Interview questions

See [interview.md](interview.md).

## Further reading

- [GitHub: Configuring OIDC in AWS](https://docs.github.com/en/actions/security-for-github-actions/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services)
- [AWS: Create an OIDC identity provider](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_create_oidc.html)
- [aws-actions/configure-aws-credentials](https://github.com/aws-actions/configure-aws-credentials)

Previous: [Day 12](../day-12-terraform-on-aws/README.md) · Next: [Day 14: CodeBuild](../day-14-codebuild/README.md)
