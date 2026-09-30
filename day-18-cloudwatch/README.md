# Day 18: Monitoring With Amazon CloudWatch

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | Free tier: 10 alarms, 10 custom metrics, 3 dashboards, 5 GB logs. Expect under $1 if you go past it | An EC2 instance with Session Manager (Day 3 or 15) |

## What you will build

Monitoring for one web server: the CloudWatch agent ships memory, disk and Nginx logs; a metric filter turns HTTP 5xx log lines into a metric; four alarms email you through SNS; a dashboard shows it all. One alarm also recovers the instance automatically.

```mermaid
flowchart LR
    EC2[EC2 + Nginx] -->|built-in| M1[CPU, status checks]
    EC2 -->|CloudWatch agent| M2[Memory, disk]
    EC2 -->|CloudWatch agent| L[Logs /aws30/nginx/*]
    L -->|metric filter| M3[Http5xx]
    M1 & M2 & M3 --> A[Alarms]
    A --> SNS[SNS aws30-alerts] --> E[Email]
    A -->|status check| R[EC2 recover]
    M1 & M2 & M3 --> D[Dashboard aws30-web]
```

## Why it matters

You cannot fix what you cannot see. Users notice outages first when nobody watches metrics and logs. CloudWatch is the default place for AWS metrics, logs and alarms, and other tools (Grafana, Datadog) often read from it.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Metric | A time series of numbers, identified by namespace, name and dimensions |
| Built-in EC2 metrics | CPU, network, disk I/O, status checks. Memory and disk space are **not** included |
| CloudWatch agent | Process on the instance that sends OS metrics and log files |
| Log group and stream | A log group per source, one stream per instance; set retention or pay forever |
| Metric filter | Pattern that counts matching log lines as a metric |
| Alarm states | `OK`, `ALARM`, `INSUFFICIENT_DATA`; actions run on state changes |
| `TreatMissingData` | What a gap in data means: breaching, not breaching, ignore or missing |
| Logs Insights | Query language for searching and aggregating logs |

## Lab

### Step 1: Allow the agent to publish

Attach the `CloudWatchAgentServerPolicy` managed policy to the instance role:

```bash
aws iam attach-role-policy --role-name <instance-role> \
  --policy-arn arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy
```

### Step 2: Deploy alarms, logs and dashboard

```bash
INSTANCE_ID=i-0123456789abcdef0 ALERT_EMAIL=you@example.com ./day-18-cloudwatch/scripts/deploy.sh
```

[templates/monitoring.yaml](templates/monitoring.yaml) creates the log groups first, so retention is set before the agent writes. Confirm the SNS email.

### Step 3: Install the agent

Open Session Manager on the instance and run [scripts/install-agent.sh](scripts/install-agent.sh). It installs Nginx and the agent and loads [agent/amazon-cloudwatch-agent.json](agent/amazon-cloudwatch-agent.json). Set `CONFIG_URL` if you use your fork.

### Step 4: Cause trouble

Run [scripts/generate-load.sh](scripts/generate-load.sh) on the instance. It sends normal requests, 404s, 20 responses of 502, then uses 100% CPU for 12 minutes. Within about 15 minutes you get two emails: `aws30-http-5xx` and `aws30-high-cpu`.

### Step 5: Query the logs

CloudWatch, Logs Insights, log group `/aws30/nginx/access`:

```text
parse @message /\"(?<method>\S+) (?<path>\S+) [^\"]*\" (?<status>\d{3})/
| stats count(*) as requests by status
| sort requests desc
```

## Verify

```bash
aws cloudwatch describe-alarms --alarm-name-prefix aws30- \
  --query 'MetricAlarms[].{name:AlarmName,state:StateValue}' --output table
aws cloudwatch get-metric-statistics --namespace AWS30/EC2 --metric-name mem_used_percent \
  --dimensions Name=InstanceId,Value=<instance-id> --statistics Average --period 300 \
  --start-time "$(date -u -d '-30 min' +%FT%TZ)" --end-time "$(date -u +%FT%TZ)"
```

Expected: `aws30-high-cpu` and `aws30-http-5xx` in `ALARM` during the test, then `OK`; memory data points every 5 minutes.

## Cleanup

```bash
./day-18-cloudwatch/scripts/cleanup.sh
```

On the instance, `sudo rm /etc/nginx/conf.d/aws30-broken.conf`, or terminate the instance with the cleanup of the day you launched it.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| No memory metric | Agent not running (`amazon-cloudwatch-agent-ctl -a status`) or role lacks `CloudWatchAgentServerPolicy` |
| Logs missing | File path wrong, or agent user `cwagent` cannot read `/var/log/nginx` |
| Alarm stuck in `INSUFFICIENT_DATA` | Dimensions in the alarm do not match the metric exactly |
| No email | SNS subscription not confirmed |
| Metric filter shows 0 | Pattern does not match your log format; test it in the console with sample lines |

## Production notes

- Alarm on symptoms users feel (errors, latency) before causes (CPU).
- Set log retention on every log group; never-expire logs are a common surprise bill.
- Use composite alarms to cut alert noise, and route alerts to chat or paging tools through SNS or Amazon Q Developer in chat applications.
- Use CloudWatch Synthetics canaries to test from outside.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [CloudWatch agent configuration file](https://docs.aws.amazon.com/AmazonCloudWatch/latest/monitoring/CloudWatch-Agent-Configuration-File-Details.html)
- [Metric filter syntax](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/FilterAndPatternSyntax.html)
- [Logs Insights query syntax](https://docs.aws.amazon.com/AmazonCloudWatch/latest/logs/CWL_QuerySyntax.html)

Previous: [Day 17](../day-17-github-actions-terraform/README.md) · Next: [Day 19: CloudTrail and Config](../day-19-cloudtrail-and-config/README.md)
