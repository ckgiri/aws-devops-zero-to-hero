# Day 23: Serverless APIs With Lambda, API Gateway and AWS SAM

| Time | Cost | You need |
| --- | --- | --- |
| 75 minutes | Free tier: 1 million Lambda requests and 1 million HTTP API calls a month (12 months for API Gateway); DynamoDB on-demand pennies | [AWS SAM CLI](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/install-sam-cli.html), Python 3.13 |

## What you will build

A notes API with no servers: an API Gateway HTTP API sends requests to one Lambda function (Python 3.13, arm64), which stores notes in DynamoDB. AWS SAM builds, tests and deploys it, with X-Ray tracing, JSON logs, throttling and an error alarm.

```mermaid
flowchart LR
    C[curl / browser] -->|HTTPS| API[HTTP API: POST /notes, GET /notes, GET /notes/id]
    API --> L[Lambda aws30-notes]
    L --> D[(DynamoDB NotesTable)]
    L --> CW[CloudWatch Logs JSON + X-Ray]
    CW --> A[Alarm aws30-notes-errors]
```

## Why it matters

Serverless removes servers, patching and idle cost: you pay per request and it scales to zero. It suits APIs, event handlers and glue code. SAM is AWS's framework for describing and deploying serverless apps as CloudFormation with short syntax.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Lambda function | Code that runs per event; up to 15 minutes, 128 MB to 10 GB memory |
| Execution environment | Reused container; code outside the handler runs once per cold start |
| Cold start | First call into a new environment; adds latency |
| HTTP API and REST API | HTTP API is cheaper and faster; REST API adds usage plans, API keys, request validation |
| SAM transform | `AWS::Serverless-2016-10-31` turns short resources into full CloudFormation |
| Policy templates | Ready-made least-privilege policies such as `DynamoDBCrudPolicy` |
| Concurrency | Number of environments running at once; account default 1,000 per Region |

## Lab

### Step 1: Unit tests (no AWS needed)

```bash
cd day-23-lambda-api-gateway-sam
python3 -m venv .venv && . .venv/bin/activate && pip install pytest boto3
python -m pytest -q tests
```

[tests/test_app.py](tests/test_app.py) swaps the DynamoDB table for a fake, so the handler logic in [src/app.py](src/app.py) is tested in milliseconds.

### Step 2: Build and deploy

```bash
sam validate --lint
sam build
sam deploy --guided      # accept the defaults from samconfig.toml
```

[template.yaml](template.yaml) defines the table, API, function, a log group with 7-day retention and the error alarm.

### Step 3: Call the API

```bash
API=$(aws cloudformation describe-stacks --stack-name aws30-notes \
  --query "Stacks[0].Outputs[?OutputKey=='ApiUrl'].OutputValue" --output text)
curl -s -X POST "$API/notes" -d '{"text":"Learn serverless"}'
curl -s "$API/notes"
curl -s "$API/notes/<id-from-first-call>"
curl -s -X POST "$API/notes" -d '{"text":""}'     # 400
```

### Step 4: Logs and traces

```bash
sam logs --stack-name aws30-notes --tail
```

In the console open **CloudWatch, X-Ray traces**: each request shows API Gateway, Lambda and the DynamoDB call with timings. The first request shows the cold start (`Initialization`).

### Step 5: Invoke locally (optional, needs Docker)

```bash
sam local invoke NotesFunction --event events/create-note.json
```

## Verify

```bash
aws lambda get-function-configuration --function-name aws30-notes \
  --query '{runtime:Runtime,arch:Architectures[0],memory:MemorySize,tracing:TracingConfig.Mode}'
```

Expected: `python3.13`, `arm64`, `256`, `Active`. The curl calls return 201, 200 and 400 as described.

## Cleanup

```bash
sam delete --stack-name aws30-notes
```

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `{"message":"Internal Server Error"}` | Function threw an error; read `sam logs` |
| `AccessDeniedException` from DynamoDB | Policy template missing or wrong table reference |
| `{"message":"Not Found"}` | Path or method not defined as an event in the template |
| `sam build` fails on Python version | Install Python 3.13 or use `sam build --use-container` |
| `429 Too Many Requests` | Throttling settings in `DefaultRouteSettings` reached |

## Production notes

- Use Powertools for AWS Lambda (Python) for structured logs, metrics, tracing and idempotency.
- Add an authorizer (JWT with Cognito or another identity provider) before exposing write routes.
- Set reserved concurrency to protect downstream systems, and use provisioned concurrency or SnapStart for latency-sensitive paths.
- Deploy with `AutoPublishAlias` and `DeploymentPreference` for gradual CodeDeploy traffic shifting.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [AWS SAM developer guide](https://docs.aws.amazon.com/serverless-application-model/latest/developerguide/what-is-sam.html)
- [Lambda execution environment lifecycle](https://docs.aws.amazon.com/lambda/latest/dg/lambda-runtime-environment.html)
- [Choosing between HTTP APIs and REST APIs](https://docs.aws.amazon.com/apigateway/latest/developerguide/http-api-vs-rest.html)

Previous: [Day 22](../day-22-dynamodb/README.md) · Next: [Day 24: SQS, SNS and EventBridge](../day-24-sqs-sns-eventbridge/README.md)
