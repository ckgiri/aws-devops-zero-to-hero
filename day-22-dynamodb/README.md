# Day 22: NoSQL Data Modeling With Amazon DynamoDB

## Overview

DynamoDB is a NoSQL database that answers in milliseconds at any scale, with no servers to manage. It works very differently from a relational database: you design the table around the questions your app asks. Today you model an orders table, query it, and protect it against double processing. By the end you can design keys that keep it fast and cheap.

DynamoDB gives single-digit millisecond reads at any scale, with no servers, patching or connection limits. It powers serverless apps (Day 23) and high-traffic systems. Teams that model it like a relational database get slow scans and high bills, so data modeling is the skill that matters.

## How it works

### How DynamoDB stores data

A table holds **items**. Each item has a **primary key** and any other attributes you like. Items in the same table can have different attributes.

```json
{ "pk": "CUSTOMER#asha", "sk": "PROFILE",              "name": "Asha Rao", "tier": "gold" }
{ "pk": "CUSTOMER#asha", "sk": "ORDER#2026-07-01#1001", "status": "SHIPPED", "total": 42.50 }
{ "pk": "CUSTOMER#asha", "sk": "ORDER#2026-07-09#1007", "status": "PENDING", "total": 18.00 }
```

The **partition key** (`pk`) decides where an item is stored. DynamoDB hashes it and spreads items across many machines. The **sort key** (`sk`) orders items that share a partition key.

All three items above share `CUSTOMER#asha`, so they sit together and come back in one request, sorted by `sk`.

### Thinking in access patterns

In a relational database you design tables, then write any query you like. In DynamoDB you list the questions first, then design keys so each question is one efficient request:

| Question | Request |
| --- | --- |
| Show Asha's profile | `GetItem` pk=`CUSTOMER#asha`, sk=`PROFILE` |
| Show Asha's orders, newest first | `Query` pk=`CUSTOMER#asha`, sk begins with `ORDER#`, descending |
| Show all pending orders | `Query` on a GSI with partition key `status` |

If a question has no matching key or index, you would need a `Scan`, which reads the whole table. That is the sign to add an index or rethink the keys.

### Reads, writes and cost

| Mode | You pay | Good for |
| --- | --- | --- |
| On-demand | Per request | New apps, spiky or unknown traffic |
| Provisioned | Per hour for set capacity (with auto scaling) | Steady, predictable traffic |

Reads are **eventually consistent** by default: a read straight after a write may, rarely, see the old value. Ask for a **strongly consistent** read when you must see the latest (costs twice as much, not available on GSIs).

### Writing safely

Two workers might process the same order at the same time. A **condition expression** makes a write succeed only if the item is in the expected state:

```bash
aws dynamodb update-item --table-name aws30-orders \
  --key '{"pk":{"S":"CUSTOMER#li"},"sk":{"S":"ORDER#2026-07-05#1004"}}' \
  --update-expression 'SET #s = :shipped' \
  --condition-expression '#s = :pending' \
  --expression-attribute-names '{"#s":"status"}' \
  --expression-attribute-values '{":shipped":{"S":"SHIPPED"},":pending":{"S":"PENDING"}}'
```

The second worker gets `ConditionalCheckFailedException` instead of shipping twice. `#s` is used because `status` is a reserved word.

### Try it: Query against Scan

After the lab loads the sample items, compare the cost of the two:

```bash
aws dynamodb query --table-name aws30-orders \
  --key-condition-expression 'pk = :c' \
  --expression-attribute-values '{":c":{"S":"CUSTOMER#asha"}}' \
  --return-consumed-capacity TOTAL --query '{items:Count,capacity:ConsumedCapacity.CapacityUnits}'

aws dynamodb scan --table-name aws30-orders \
  --return-consumed-capacity TOTAL --query '{items:Count,capacity:ConsumedCapacity.CapacityUnits}'
```

With 6 items the numbers are tiny and similar. The Query reads only Asha's partition; the Scan reads every item. With a million items, the Query cost stays the same and the Scan cost grows a million times.

### Key terms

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

### Common beginner mistakes

- Designing tables like SQL tables (one per entity) and then needing joins.
- Low-variety partition keys, such as `status`, on the main table. They create hot partitions.
- Using Scan with a filter and thinking it is cheap. You pay for everything scanned.
- Forgetting pagination: one response returns at most 1 MB.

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
