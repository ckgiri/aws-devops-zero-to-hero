# Day 22: NoSQL Data Modeling With Amazon DynamoDB

| Time | Cost | You need |
| --- | --- | --- |
| 60 minutes | Free tier covers 25 GB and on-demand use in this lab costs fractions of a cent | AWS CLI; Python 3 and Boto3 for the optional part |

## What you will build

An `aws30-orders` table designed from its access patterns: one partition per customer holding a profile and orders, a global secondary index to find pending orders, a conditional write that blocks double shipping, TTL that expires carts, and point-in-time recovery.

```mermaid
flowchart LR
    subgraph T[Table aws30-orders]
        P1["pk CUSTOMER#asha<br/>sk PROFILE | ORDER#2026-07-01#1001 | ORDER#..."]
        P2["pk CUSTOMER#li<br/>sk PROFILE | ORDER#... | CART (TTL)"]
    end
    T -->|status + created_at| G[GSI status-created_at]
    Q1[Orders of a customer] --> T
    Q2[All PENDING orders] --> G
```

## Why it matters

DynamoDB gives single-digit millisecond reads at any scale, with no servers, patching or connection limits. It powers serverless apps (Day 23) and high-traffic systems. Teams that model it like a relational database get slow scans and high bills, so data modeling is the skill that matters.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Partition key (`pk`) | Decides which partition stores the item; spread traffic across many values |
| Sort key (`sk`) | Orders items inside a partition; enables `begins_with` and ranges |
| Item collection | All items with the same partition key |
| Query and Scan | Query reads one partition; Scan reads the whole table |
| GSI | A second key on the same data, kept up to date for you (eventually consistent) |
| On-demand and provisioned | Pay per request, or set capacity and auto scale it |
| Conditional write | Write only if a condition holds; the basis of safe concurrency |
| TTL | Deletes items after a timestamp at no cost |
| Streams | Ordered change log of items, often consumed by Lambda |

## Design first

| Access pattern | Operation |
| --- | --- |
| Get a customer profile | `GetItem` pk=`CUSTOMER#id`, sk=`PROFILE` |
| List a customer's orders, newest first | `Query` pk=`CUSTOMER#id`, sk begins with `ORDER#`, descending |
| List all pending orders by date | `Query` GSI `status-created_at`, status=`PENDING` |
| Ship an order exactly once | `UpdateItem` with condition `status = PENDING` |
| Abandoned carts disappear | TTL on `expires_at` |

The sort key `ORDER#<date>#<id>` sorts orders by date without an extra index.

## Lab

### Step 1: Create the table

```bash
./day-22-dynamodb/scripts/create-table.sh
```

[scripts/create-table.sh](scripts/create-table.sh) creates an on-demand, encrypted table with deletion protection, then enables TTL and PITR.

### Step 2: Run the access patterns

```bash
./day-22-dynamodb/scripts/queries.sh
```

[scripts/queries.sh](scripts/queries.sh) loads [data/items.json](data/items.json) and runs the five patterns plus a Scan for comparison. Step 5 fails with `ConditionalCheckFailedException`: that is the protection working.

### Step 3 (optional): The same in Python

```bash
cd day-22-dynamodb/python
python3 -m venv .venv && . .venv/bin/activate && pip install boto3
python orders.py customer asha
python orders.py pending
```

[python/orders.py](python/orders.py) also handles pagination with `LastEvaluatedKey`, which CLI users often forget.

### Step 4: Point-in-time recovery

```bash
aws dynamodb describe-continuous-backups --table-name aws30-orders \
  --query 'ContinuousBackupsDescription.PointInTimeRecoveryDescription'
```

You could restore to any second in the last 35 days, always into a new table.

## Verify

```bash
aws dynamodb describe-table --table-name aws30-orders \
  --query 'Table.{status:TableStatus,items:ItemCount,billing:BillingModeSummary.BillingMode,gsi:GlobalSecondaryIndexes[0].IndexStatus}'
```

Expected: `ACTIVE`, `PAY_PER_REQUEST`, GSI `ACTIVE`. `ItemCount` updates about every 6 hours.

## Cleanup

```bash
./day-22-dynamodb/scripts/cleanup.sh
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `ValidationException: Query condition missed key schema element` | Query needs the partition key with `=`; use the right index |
| GSI query misses a new item | GSIs are eventually consistent; retry after a moment |
| `ResourceInUseException` on delete | Deletion protection is on; the cleanup script turns it off first |
| `ProvisionedThroughputExceededException` | Hot partition or low provisioned capacity; spread keys or use on-demand |
| Reserved word error (`status`) | Use `ExpressionAttributeNames` such as `#s` |

## Production notes

- Write down access patterns before creating tables. Changing keys later means a migration.
- Use on-demand for new or spiky workloads; switch to provisioned with auto scaling when traffic is steady.
- Turn on PITR and deletion protection for production tables.
- Use DynamoDB Streams with Lambda for events, and global tables for multi-Region apps.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Best practices for DynamoDB](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/best-practices.html)
- [Using global secondary indexes](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/GSI.html)
- [Condition expressions](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/Expressions.ConditionExpressions.html)

Previous: [Day 21](../day-21-rds/README.md) · Next: [Day 23: Lambda, API Gateway and SAM](../day-23-lambda-api-gateway-sam/README.md)
