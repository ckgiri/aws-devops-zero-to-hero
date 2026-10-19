# Day 22 Interview Questions: DynamoDB

<details>
<summary>1. When would you choose DynamoDB over RDS?</summary>

When access patterns are known, simple key lookups dominate, and you need predictable low latency at large or spiky scale without managing connections. Choose RDS for ad hoc queries, joins and complex transactions across many tables.

</details>

<details>
<summary>2. What is a hot partition and how do you avoid it?</summary>

One partition key value receiving far more traffic than others, which throttles even when total capacity is free. Use high-cardinality keys, add a random or calculated suffix for write-heavy keys, and cache hot reads.

</details>

<details>
<summary>3. GSI or LSI?</summary>

A GSI has a different partition key, can be added any time, has its own capacity and is eventually consistent. An LSI shares the partition key, must be created with the table, supports strongly consistent reads and limits an item collection to 10 GB.

</details>

<details>
<summary>4. How do you prevent two processes from overwriting each other?</summary>

Use conditional writes, for example a version number attribute checked with `ConditionExpression` (optimistic locking). For several items at once, use `TransactWriteItems`.

</details>

<details>
<summary>5. Why is Scan discouraged?</summary>

It reads every item and charges for all of them, even when a filter returns few. Design keys or indexes so the question becomes a Query.

</details>

<details>
<summary>6. How do you react to every new order?</summary>

Enable DynamoDB Streams and attach a Lambda function, or send changes to EventBridge Pipes. Each change arrives once per shard in order.

</details>
