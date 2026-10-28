# Day 24 Interview Questions: SQS, SNS and EventBridge

<details>
<summary>1. SQS, SNS or EventBridge: when do you use each?</summary>

SQS to buffer work for one consumer group with retries. SNS to push the same message to many subscribers fast. EventBridge to route events by content, receive AWS and SaaS events, archive and replay, or run schedules.

</details>

<details>
<summary>2. A message is processed twice. Why, and what do you do?</summary>

Standard queues deliver at least once, and a message reappears if the visibility timeout expires before it is deleted. Make the consumer idempotent and set the visibility timeout above the maximum processing time.

</details>

<details>
<summary>3. What is a dead-letter queue for?</summary>

It collects messages that failed `maxReceiveCount` times, so one bad message does not block or loop forever. Alarm on it, inspect, fix, then redrive.

</details>

<details>
<summary>4. Why combine SNS with SQS (fan-out)?</summary>

SNS delivers once to each subscriber, and each subscribed queue buffers its own copy. Every consumer then scales, retries and fails independently.

</details>

<details>
<summary>5. Standard or FIFO queue?</summary>

Standard has nearly unlimited throughput with best-effort ordering. FIFO keeps order within a message group and removes duplicates within 5 minutes, with lower throughput limits.

</details>

<details>
<summary>6. How does Lambda scale with SQS?</summary>

The event source mapping polls the queue and adds concurrent batches as the backlog grows. Limit it with reserved concurrency or the maximum concurrency setting to protect downstream systems.

</details>
