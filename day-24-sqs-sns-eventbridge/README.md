# Day 24: Event-Driven Architecture With SQS, SNS and EventBridge

## Overview

When services call each other directly, one slow or broken service drags down the rest. Queues and events let them work independently. SQS holds messages until workers are ready, SNS pushes one message to many subscribers, and EventBridge routes events by their content. Today you build an order flow with all three, plus a dead-letter queue for failures.

When services call each other directly, one slow or failing service breaks the others. Queues and events decouple them: producers keep working while consumers catch up, retry or scale. Most AWS architectures use these three services, and the differences between them are a classic interview question.

## How it works

### Direct calls and their problem

Say the shop's order service calls the email, warehouse and invoice services directly. If the warehouse service is slow, every order waits. If it is down, orders fail. During a sale, all services must scale at the same moment.

### Putting a message in between

With a queue or event bus in the middle, the order service records "order placed" and moves on. Other services read that message when they are ready.

```text
Order service ──► EventBridge bus ──► rule: total ≥ 100 ──► SNS ──► email
                                  └─► rule: all orders ──► SQS ──► Lambda worker
                                                              └─► after 3 failures ──► DLQ
```

The producer does not know or care who listens. You can add a new consumer later without changing it.

### Which service for which job

| You need to | Use | Why |
| --- | --- | --- |
| Hand work to workers and retry on failure | SQS | Messages wait safely until processed |
| Tell many systems about one thing, right now | SNS | Pushes a copy to every subscriber |
| Route events by their content | EventBridge | Rules match fields, such as amount or type |
| React to AWS service events | EventBridge | Receives events from most AWS services |
| Keep strict order | SQS FIFO | Ordered within a message group |

### The life of an SQS message

```text
send     → message stored (up to 14 days)
receive  → message hidden for the visibility timeout (here 60 s)
success  → consumer deletes it → done
failure  → timeout expires → message visible again → retried
3rd fail → moved to the dead-letter queue (maxReceiveCount = 3)
```

Lambda's SQS integration handles receive and delete for you. With **partial batch responses**, your function reports only the failed message IDs, so successful messages in the same batch are not retried.

### An EventBridge event and rule

The shop sends:

```json
{ "Source": "aws30.shop", "DetailType": "OrderPlaced",
  "Detail": "{\"orderId\": \"1002\", \"total\": 250}" }
```

This rule pattern matches orders of 100 or more:

```json
{ "source": ["aws30.shop"], "detail-type": ["OrderPlaced"],
  "detail": { "total": [{ "numeric": [">=", 100] }] } }
```

### Try it: a queue by hand

In CloudShell:

```bash
Q=$(aws sqs create-queue --queue-name aws30-try --query QueueUrl --output text)
aws sqs send-message --queue-url $Q --message-body "hello queue"
aws sqs receive-message --queue-url $Q --visibility-timeout 20 \
  --query 'Messages[0].[Body,ReceiptHandle]' --output text
aws sqs receive-message --queue-url $Q --query 'Messages'      # empty: the message is hidden
```

Wait 20 seconds and receive again: the message is back, because you never deleted it. That is how retries happen. Clean up:

```bash
aws sqs delete-queue --queue-url $Q
```

### Key terms

| Service | Model | Use it for |
| --- | --- | --- |
| SQS | Queue: one consumer group pulls messages | Buffering work, smoothing spikes, retries |
| SNS | Pub/sub: pushes each message to every subscriber | Fan-out to email, SMS, HTTP, queues, Lambda |
| EventBridge | Event bus with content-based rules | Routing events by their fields, SaaS and AWS service events, schedules |

| Term | Plain meaning |
| --- | --- |
| Visibility timeout | How long a received message stays hidden; set it longer than processing time |
| DLQ and `maxReceiveCount` | After N failed receives, the message moves to the DLQ for inspection |
| Partial batch response | Lambda returns only failed message IDs so successful ones are not retried |
| Standard and FIFO | Standard: at-least-once, best-effort order. FIFO: ordered, exactly-once processing |
| Event pattern | JSON filter on event fields, including numeric ranges and prefixes |
| Idempotency | Processing the same message twice has the same result as once |

### Common beginner mistakes

- Visibility timeout shorter than processing time, so messages are processed twice.
- No dead-letter queue, so one bad message retries forever.
- No alarm on the DLQ, so failures pile up unnoticed.
- Assuming exactly-once delivery. Make consumers safe to run twice.

| Time | Cost | You need |
| --- | --- | --- |
| 75 minutes | Free tier: 1 million SQS requests and 1 million SNS publishes a month; EventBridge custom events $1 per million. This lab costs under $0.01 | SAM CLI (Day 23) |

## What you will build

An order flow where services do not call each other directly. The shop publishes `OrderPlaced` events to a custom EventBridge bus. One rule emails large orders through SNS. Another sends every order to an SQS queue, where a Lambda function processes batches, reports partial failures, and failed messages move to a dead-letter queue (DLQ) with an alarm.

```mermaid
flowchart LR
    S[Shop: put-events] --> B[EventBridge bus aws30-orders]
    B -->|rule: total >= 100| T[SNS aws30-big-orders] --> E[Email]
    B -->|rule: all orders| Q[SQS aws30-orders]
    Q --> L[Lambda aws30-order-consumer]
    Q -->|after 3 failed receives| D[SQS DLQ] --> A[Alarm] --> T
```

## Lab

### Step 1: Deploy

```bash
cd day-24-sqs-sns-eventbridge
sam build && sam deploy --guided --stack-name aws30-events --capabilities CAPABILITY_IAM
```

Enter your email for `AlertEmail` and confirm the SNS subscription. [template.yaml](template.yaml) creates the bus, two rules, the topic, the queue with its DLQ, the consumer function and the DLQ alarm. Resource policies allow only these rules to publish.

### Step 2: Send events and watch

```bash
./scripts/inspect.sh
```

[scripts/inspect.sh](scripts/inspect.sh) publishes the 3 events in [events/orders.json](events/orders.json):

- Order 1001 ($42.50): processed by Lambda only.
- Order 1002 ($250): processed, and an email "Big order 1002 placed for $250." arrives.
- Order 1003 is marked `poison`: [src/consumer.py](src/consumer.py) fails it 3 times, then SQS moves it to the DLQ and the alarm emails you.

### Step 3: Read the logs

```bash
sam logs --stack-name aws30-events --name ConsumerFunction --start-time '10min ago'
```

### Step 4: Redrive

In a real incident you fix the bug, then move messages back:

```bash
./scripts/redrive.sh
```

Here the poison message fails again and returns to the DLQ: proof that redrive without a fix just repeats the failure.

## Verify

```bash
aws cloudwatch describe-alarms --alarm-names aws30-orders-dlq-not-empty --query 'MetricAlarms[0].StateValue'
aws events list-rules --event-bus-name aws30-orders --query 'Rules[].Name'
```

Expected: `ALARM` while the DLQ holds the poison message, and two rules.

## Cleanup

```bash
sam delete --stack-name aws30-events
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `put-events` succeeds but nothing happens | Event `Source` or `DetailType` does not match the rule pattern exactly |
| Rule matches but target gets nothing | Resource policy on the queue or topic does not allow the rule ARN |
| Messages processed many times | Visibility timeout shorter than processing, or function not idempotent |
| Whole batch retried for one bad message | `ReportBatchItemFailures` missing or handler returns the wrong shape |
| No email | SNS subscription not confirmed |

## Production notes

- Make consumers idempotent (for example a DynamoDB conditional write on the message ID), because standard queues and EventBridge deliver at least once.
- Set a DLQ on every queue and an alarm on every DLQ.
- Use EventBridge archive and replay for recovering from bugs, and the schema registry to document events.
- Use FIFO queues only when order matters; they have lower throughput limits.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Amazon SQS dead-letter queues](https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-dead-letter-queues.html)
- [Lambda partial batch responses for SQS](https://docs.aws.amazon.com/lambda/latest/dg/services-sqs-errorhandling.html)
- [EventBridge event patterns](https://docs.aws.amazon.com/eventbridge/latest/userguide/eb-event-patterns.html)

Previous: [Day 23](../day-23-lambda-api-gateway-sam/README.md) · Next: [Day 25: Docker and ECR](../day-25-docker-and-ecr/README.md)
