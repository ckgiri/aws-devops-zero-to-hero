# Day 28: Secrets Manager, Parameter Store and KMS

## Overview

Applications need passwords, API keys and settings, and those must never sit in code or Git. AWS Secrets Manager and Parameter Store keep them safe, and AWS KMS manages the encryption keys underneath. Today you store a secret and settings, read them from code and see how encryption keys protect data. By the end you know where every kind of secret belongs.

Passwords in code, `.env` files committed to Git and plain environment variables are among the most common causes of breaches. AWS gives you a managed place for secrets, encryption keys you control, and an audit trail of every use. Every earlier day that needed a secret (RDS on Day 21, ECS on Day 26) should read it from here.

## How it works

### Where secrets should not live

| Place | Why it is risky |
| --- | --- |
| Source code | Everyone with repo access sees it; it stays in Git history forever |
| `.env` file in Git | Same as code, and often copied around |
| Plain environment variables in a task definition | Visible to anyone who can read the task definition |
| CI logs | Easy to print by accident |
| Chat and tickets | Copied, searchable, never deleted |

Bots scan public GitHub repositories for AWS keys within minutes of a push.

### Where they should live

```text
App (ECS task, Lambda, EC2 role)
  ├─ GetParametersByPath /aws30/app/   → Parameter Store (settings, simple secrets)
  └─ GetSecretValue aws30/app/db       → Secrets Manager (credentials, rotation)
              both encrypted with KMS key alias/aws30-app
              every read logged in CloudTrail
```

Access is controlled by IAM, so each app can read only its own path.

### Parameter Store or Secrets Manager

| | Parameter Store | Secrets Manager |
| --- | --- | --- |
| Cost | Standard tier free | About $0.40 per secret a month |
| Encryption | `SecureString` uses KMS | Always encrypted with KMS |
| Automatic rotation | No | Yes, with Lambda; built in for RDS |
| Size | Up to 4 KB (8 KB advanced) | Up to 64 KB |
| Typical use | Feature flags, URLs, API keys | Database passwords, OAuth secrets |

### How KMS fits in

KMS keeps encryption keys inside hardware security modules. You never see the key itself; you ask KMS to encrypt, decrypt or create data keys, and IAM plus the **key policy** decide who may.

- **AWS managed keys** (`aws/s3`, `aws/ssm`) are free and work automatically, but you cannot change their policy.
- **Customer managed keys** cost $1 a month, and you control who uses them, rotation and deletion.

Deleting a key makes all data encrypted with it unreadable, which is why KMS makes you wait at least 7 days.

### Reading a secret from code

```python
import json, boto3

secret = json.loads(
    boto3.client("secretsmanager").get_secret_value(SecretId="aws30/app/db")["SecretString"]
)
db_password = secret["password"]     # never print or log this
```

Read secrets at startup or with a short cache, so rotated values are picked up.

### Try it: store and read a parameter

```bash
aws ssm put-parameter --name /aws30/try/greeting --type String --value "hello"
aws ssm put-parameter --name /aws30/try/token --type SecureString --value "s3cr3t-demo"
aws ssm get-parameter --name /aws30/try/token --query Parameter.Value --output text
aws ssm get-parameter --name /aws30/try/token --with-decryption --query Parameter.Value --output text
aws ssm delete-parameters --names /aws30/try/greeting /aws30/try/token
```

The first `get-parameter` prints a long encrypted string. With `--with-decryption` you see the value, but only because your role is allowed to use the KMS key. Open **CloudTrail, Event history** and filter by event source `kms.amazonaws.com`: your `Decrypt` call is there.

### Key terms

| Term | Plain meaning |
| --- | --- |
| Secrets Manager | Stores secrets, rotates them with Lambda, replicates across Regions; per-secret cost |
| Parameter Store | Hierarchical config; `String`, `StringList` and `SecureString`; standard tier free |
| KMS key | Key that never leaves KMS; you call it to encrypt, decrypt or create data keys |
| AWS managed and customer managed keys | AWS managed: free, fixed policy. Customer managed: your policy, rotation and grants |
| Key policy | The resource policy that decides who can use or manage a key |
| Envelope encryption | Encrypt data with a data key, encrypt the data key with KMS, store both |
| `kms:ViaService` | Condition allowing key use only through specific services |

### Common beginner mistakes

- Echoing secrets in scripts or CI logs to "check they work".
- Granting `kms:Decrypt` on `*` instead of one key.
- Caching secrets forever, so rotation breaks the app.
- Scheduling deletion of a KMS key that old backups still need.

| Time | Cost | You need |
| --- | --- | --- |
| 60 minutes | KMS key $1 a month (prorated, about $0.03 for a day), secret $0.40 a month prorated, standard parameters free. Under $0.10 for the lab | AWS CLI, Python 3 with Boto3 for the optional step, OpenSSL |

## What you will build

A clean way to give apps configuration and secrets: a customer-managed KMS key with rotation, a database secret in Secrets Manager encrypted with it, plain and encrypted parameters in Parameter Store, a least-privilege read policy, a Python loader with caching, and a hands-on demo of envelope encryption.

```mermaid
flowchart LR
    APP[App: ECS task, Lambda, EC2] -->|GetParametersByPath| PS[Parameter Store /aws30/app/*]
    APP -->|GetSecretValue| SM[Secrets Manager aws30/app/db]
    PS -->|SecureString| KMS[KMS alias/aws30-app]
    SM --> KMS
    SM -->|optional rotation Lambda| DB[(Database)]
    CT[CloudTrail] -.->|logs every Decrypt| KMS
```

## When to use which

| Need | Use |
| --- | --- |
| Feature flags, URLs, log levels | Parameter Store `String` |
| API keys you rotate by hand | Parameter Store `SecureString` |
| Database passwords with automatic rotation | Secrets Manager |
| Encrypting your own files or fields | KMS data keys (envelope encryption) |

## Lab

### Step 1: Create the key, secret and parameters

```bash
./day-28-secrets-and-kms/scripts/setup.sh
```

[scripts/setup.sh](scripts/setup.sh) generates the password inside AWS with `get-random-password`, so it never appears in your shell history.

### Step 2: Read them as an app would

```bash
aws ssm get-parameters-by-path --path /aws30/app/ --with-decryption \
  --query 'Parameters[].Name'
cd day-28-secrets-and-kms/python && python get_config.py
```

[python/get_config.py](python/get_config.py) loads all parameters under a path and caches the secret for 5 minutes so rotation is picked up without a restart. It prints names and lengths only.

### Step 3: Least privilege

Read [policies/app-read-config.json](policies/app-read-config.json). It allows reading only `aws30/app/*` and decrypting with the key only through Secrets Manager or SSM, so the role cannot call `kms:Decrypt` on arbitrary data.

### Step 4: Envelope encryption

```bash
./day-28-secrets-and-kms/scripts/kms-demo.sh
```

[scripts/kms-demo.sh](scripts/kms-demo.sh) encrypts a short note directly with KMS, then encrypts 5 MB locally with a data key, keeping only the wrapped key. This is how S3, EBS and RDS encryption work behind the scenes.

### Step 5: See the audit trail

CloudTrail event history, filter **Event source** `kms.amazonaws.com`: each `Decrypt` and `GenerateDataKey` call is logged with the caller.

## Verify

```bash
aws kms get-key-rotation-status --key-id alias/aws30-app
aws secretsmanager describe-secret --secret-id aws30/app/db --query '{kms:KmsKeyId,lastChanged:LastChangedDate}'
```

Expected: `KeyRotationEnabled: true`, and the secret uses `alias/aws30-app`.

## Cleanup

```bash
./day-28-secrets-and-kms/scripts/cleanup.sh
```

KMS keys cannot be deleted at once; the script schedules deletion after the 7-day minimum.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `AccessDeniedException` calling `kms:Decrypt` | Role lacks `kms:Decrypt` on the key, or the key policy does not allow the account |
| `ParameterNotFound` | Wrong path or Region; names are case-sensitive |
| `ResourceExistsException` creating the secret | A deleted secret with that name is still in its recovery window; restore it or wait |
| App still uses the old password after rotation | It caches forever; add a TTL like the Python example |
| `ThrottlingException` from SSM | Too many reads at startup; cache values or raise the throughput setting |

## Production notes

- Turn on automatic rotation for database secrets (RDS can manage this for you, as on Day 21).
- Use the Lambda and ECS integrations: the Parameters and Secrets Lambda extension, and the ECS `secrets` field.
- Scan repositories for leaked secrets (GitHub secret scanning, gitleaks) and rotate anything that leaks.
- Use separate keys per data class or environment, and restrict key administrators from using keys.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Choosing between Secrets Manager and Parameter Store](https://docs.aws.amazon.com/prescriptive-guidance/latest/secure-sensitive-data-secrets-manager-terraform/secrets-manager-vs-parameter-store.html)
- [AWS KMS concepts](https://docs.aws.amazon.com/kms/latest/developerguide/concepts.html)
- [Rotate Secrets Manager secrets](https://docs.aws.amazon.com/secretsmanager/latest/userguide/rotating-secrets.html)

Previous: [Day 27](../day-27-eks/README.md) · Next: [Day 29: Cost, Well-Architected and GuardDuty](../day-29-cost-well-architected-guardduty/README.md)
