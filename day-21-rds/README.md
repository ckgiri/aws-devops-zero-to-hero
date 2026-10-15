# Day 21: Managed Databases With Amazon RDS for PostgreSQL

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | db.t4g.micro is free tier eligible (750 hours); otherwise about $0.016 per hour. Secret $0.40 a month, prorated. **Destroy when done** | Terraform, default VPC |

## What you will build

A private, encrypted PostgreSQL 17 database whose master password lives in Secrets Manager. You connect through a client instance with Session Manager, load data, take a snapshot, restore it to a new instance and see how Multi-AZ failover works.

```mermaid
flowchart LR
    You -->|Session Manager| C[EC2 aws30-db-client]
    C -->|5432, TLS| DB[(RDS aws30-db PostgreSQL 17)]
    C -->|GetSecretValue| SM[Secrets Manager master secret]
    DB --> B[Automated backups + PITR]
    DB -.->|optional Multi-AZ| SB[(Standby in another AZ)]
    B --> R[(aws30-db-restore)]
```

## Why it matters

Running a database on EC2 means you own backups, patching, replication and failover. RDS does those for you, so teams can focus on schema and queries. Knowing its limits (restores create new instances, failover changes the IP behind a DNS name) is a common interview topic.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| DB subnet group | Subnets RDS may place the database in |
| Parameter group | Engine settings such as `rds.force_ssl` |
| Automated backups | Daily snapshot plus transaction logs, for point-in-time restore |
| Manual snapshot | Kept until you delete it |
| Multi-AZ | Synchronous standby in another zone; automatic failover, same endpoint |
| Read replica | Asynchronous copy for read traffic; can be promoted |
| `manage_master_user_password` | RDS creates and rotates the password in Secrets Manager |
| Aurora | AWS-built MySQL and PostgreSQL compatible engine with shared storage |

## Lab

### Step 1: Deploy

```bash
cd day-21-rds/terraform
terraform init && terraform apply
```

[terraform/main.tf](terraform/main.tf) creates the security groups (database accepts only the client group), subnet group, a parameter group that forces TLS, the database (about 10 minutes) and the client instance.

### Step 2: Connect and load data

```bash
aws ssm start-session --target "$(terraform output -raw client_instance_id)"
```

On the instance, fetch [scripts/connect.sh](scripts/connect.sh) and [sql/schema.sql](sql/schema.sql) from your fork (or paste them), then:

```bash
export DB_HOST=<db_endpoint output> SECRET_ARN=<db_secret_arn output>
./connect.sh -f schema.sql
./connect.sh -c "SELECT customer, sum(amount_usd) FROM orders GROUP BY 1 ORDER BY 2 DESC LIMIT 5;"
```

### Step 3: Snapshot and restore

From your laptop:

```bash
./day-21-rds/scripts/snapshot-and-restore.sh
```

Connect to the new endpoint with `DB_HOST` set to it: the 10,000 rows are there. Note the different endpoint: a restore never overwrites the original.

### Step 4 (optional, 1 hour max): Multi-AZ failover

```bash
terraform apply -var multi_az=true          # about 15 minutes
aws rds reboot-db-instance --db-instance-identifier aws30-db --force-failover
```

Run `connect.sh -c "select now();"` in a loop on the client. Expect 30 to 60 seconds of errors, then it works again with the same endpoint.

## Verify

```bash
aws rds describe-db-instances --db-instance-identifier aws30-db \
  --query 'DBInstances[0].{status:DBInstanceStatus,encrypted:StorageEncrypted,public:PubliclyAccessible,multiAZ:MultiAZ}'
```

Expected: `available`, `encrypted: true`, `public: false`.

## Cleanup

```bash
./day-21-rds/scripts/cleanup.sh
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `psql` hangs | Client not in `aws30-db-client` group, or database still creating |
| `no pg_hba.conf entry ... no encryption` | Use `sslmode=require`; the parameter group forces TLS |
| `AccessDeniedException` on the secret | Client role needs `GetSecretValue` on that secret ARN |
| `InvalidParameterCombination` for engine version | Version not offered in your Region; run `aws rds describe-db-engine-versions --engine postgres` |
| Restore slow | Normal: 10 to 20 minutes, depends on size |

## Production notes

- Turn on deletion protection, keep a final snapshot, and set backup retention to 7 to 35 days.
- Use Multi-AZ for production, and read replicas for read scaling or cross-Region recovery.
- Put RDS Proxy in front of Lambda or many short-lived connections.
- Use IAM database authentication or rotated secrets; never store passwords in code.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Multi-AZ deployments](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/Concepts.MultiAZ.html)
- [Password management with Secrets Manager](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/rds-secrets-manager.html)
- [Backing up and restoring](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/CHAP_CommonTasks.BackupRestore.html)

Previous: [Day 20](../day-20-alb-and-auto-scaling/README.md) · Next: [Day 22: DynamoDB](../day-22-dynamodb/README.md)
