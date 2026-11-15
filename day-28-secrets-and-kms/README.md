# Day 28: Secrets Manager, Parameter Store and KMS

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

## Why it matters

Passwords in code, `.env` files committed to Git and plain environment variables are among the most common causes of breaches. AWS gives you a managed place for secrets, encryption keys you control, and an audit trail of every use. Every earlier day that needed a secret (RDS on Day 21, ECS on Day 26) should read it from here.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Secrets Manager | Stores secrets, rotates them with Lambda, replicates across Regions; per-secret cost |
| Parameter Store | Hierarchical config; `String`, `StringList` and `SecureString`; standard tier free |
| KMS key | Key that never leaves KMS; you call it to encrypt, decrypt or create data keys |
| AWS managed and customer managed keys | AWS managed: free, fixed policy. Customer managed: your policy, rotation and grants |
| Key policy | The resource policy that decides who can use or manage a key |
| Envelope encryption | Encrypt data with a data key, encrypt the data key with KMS, store both |
| `kms:ViaService` | Condition allowing key use only through specific services |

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
