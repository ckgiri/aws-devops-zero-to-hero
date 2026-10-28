# Day 24: Event-Driven Architecture With SQS, SNS and EventBridge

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

## Why it matters

When services call each other directly, one slow or failing service breaks the others. Queues and events decouple them: producers keep working while consumers catch up, retry or scale. Most AWS architectures use these three services, and the differences between them are a classic interview question.

## Core concepts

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
