# Day 21: Managed Databases With Amazon RDS for PostgreSQL

## Overview

Most applications keep their important data in a relational database. Amazon RDS runs databases such as PostgreSQL for you, including backups, patching and failover. Today you create a private, encrypted database, load data, restore a backup and see failover. By the end you know what RDS handles for you and what you still own.

Running a database on EC2 means you own backups, patching, replication and failover. RDS does those for you, so teams can focus on schema and queries. Knowing its limits (restores create new instances, failover changes the IP behind a DNS name) is a common interview topic.

## How it works

### What "managed database" means

With PostgreSQL on your own EC2 server, you install it, tune it, patch it, back it up, test restores, set up a standby and handle failover. With RDS, AWS does those jobs. You still own the parts that are specific to your app.

| AWS handles | You handle |
| --- | --- |
| Hardware, OS and database engine installation | Schema, tables and indexes |
| Minor version patches in your maintenance window | Query performance |
| Daily backups and transaction log storage | Choosing backup retention and testing restores |
| Standby and failover (Multi-AZ) | Retry logic in your app |
| Encryption at rest when enabled | Users, passwords and who can connect |

### Where the database lives

```text
VPC
├─ private subnet, zone a ── RDS primary (aws30-db)
├─ private subnet, zone b ── (Multi-AZ standby, if enabled)
└─ app servers in group aws30-db-client ──► port 5432 allowed only from this group
```

The database has no public IP. Only resources in the allowed security group can connect. You reach it for admin work from a small client instance through Session Manager.

### Connecting

RDS gives you an **endpoint**, a DNS name such as `aws30-db.abc123.us-east-1.rds.amazonaws.com`. Apps connect to the name, never an IP, because the IP changes during failover.

```bash
psql "host=aws30-db.abc123.us-east-1.rds.amazonaws.com dbname=appdb user=app_admin sslmode=require"
```

`sslmode=require` encrypts the connection. This lab's parameter group refuses unencrypted connections.

### Backups and restores

| Type | Kept for | Restore to |
| --- | --- | --- |
| Automated backups | 1 to 35 days (this lab: 1) | Any second in that window (point-in-time restore) |
| Manual snapshots | Until you delete them | The moment the snapshot was taken |

Every restore creates a **new** database with a **new** endpoint. The original is untouched. Your app must be pointed at the new endpoint.

### Multi-AZ and read replicas

| | Multi-AZ | Read replica |
| --- | --- | --- |
| Purpose | Stay available if the primary fails | Spread read traffic, or keep a copy in another Region |
| Copy timing | At the same moment (synchronous) | A little behind (asynchronous) |
| Can you read from it? | No | Yes |
| On failure | Automatic failover, same endpoint, about 1 minute | Manual promotion to a standalone database |

### Try it: useful first queries

Once connected with `connect.sh` in the lab, try these inside `psql`:

```sql
SELECT version();                                   -- engine version
\dt                                                 -- list tables
SELECT count(*), round(avg(amount_usd), 2) FROM orders;
EXPLAIN ANALYZE SELECT * FROM orders WHERE created_at > now() - interval '1 hour';
SELECT ssl, version FROM pg_stat_ssl WHERE pid = pg_backend_pid();   -- proves TLS is used
```

The `EXPLAIN ANALYZE` output shows `Index Scan using orders_created_at_idx`. Drop the index (`DROP INDEX orders_created_at_idx;`), run it again, and it becomes `Seq Scan`: reading the whole table. That difference grows with data, and it is why indexes matter.

### Key terms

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

### Common beginner mistakes

- Making the database publicly accessible "to connect from my laptop".
- Connecting by IP address instead of the endpoint name.
- Expecting a restore to overwrite the existing database.
- Leaving a lab database running for weeks; RDS bills every hour.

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
