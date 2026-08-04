# Day 7: Route 53 and DNS for Engineers

| Time | Cost | You need |
| --- | --- | --- |
| 90 minutes | A hosted zone is billed monthly, but AWS does not charge for a zone deleted within 12 hours of creation. Delete it today. Queries in this lab cost fractions of a cent. | Day 5 VPC |

## What you will build

- A **private hosted zone** `aws30.internal` attached to your VPC.
- A, CNAME and weighted records.
- A record set change file you can review like code.

```mermaid
flowchart LR
    APP[Instance in aws30-vpc] -->|"db.aws30.internal?"| R[Route 53 Resolver<br/>VPC .2 address]
    R --> PHZ[(Private hosted zone<br/>aws30.internal)]
    PHZ -->|10.20.10.25| APP
    OUT[Anyone outside the VPC] -.->|NXDOMAIN| R2[Public DNS]
```

## Why it matters

Services find each other by name. Load balancers, databases and APIs all change IPs; DNS hides that. Route 53 also does routing decisions: weighted traffic splitting for releases, failover to a standby region, and latency-based routing to the closest region.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Hosted zone | A container of DNS records for one domain |
| Public hosted zone | Answers queries from the internet |
| Private hosted zone | Answers only inside the VPCs you associate with it |
| Alias record | Route 53 extension that points a name (even the zone apex) at an AWS resource such as an ALB or CloudFront; free to query |
| TTL | How long resolvers cache the answer |
| Routing policy | Simple, weighted, latency, failover, geolocation, geoproximity, multivalue, IP-based |
| Health check | Route 53 probes an endpoint and stops returning unhealthy records |

## See real DNS first

```bash
dig +short NS amazon.com
dig +noall +answer aws.amazon.com
```

Output on 2026-12-14 (yours will differ):

```text
ns-1447.awsdns-52.org.
ns-1707.awsdns-21.co.uk.
aws.amazon.com.               2430  IN  CNAME  tp.8e49140c2-frontier.amazon.com.
tp.8e49140c2-frontier.amazon.com. 58 IN  CNAME  dr49lng3n1n2s.cloudfront.net.
dr49lng3n1n2s.cloudfront.net. 57    IN  A      108.158.232.63
```

Amazon's own domains use Route 53 name servers (`awsdns`), and `aws.amazon.com` is a chain of CNAMEs ending at CloudFront. Notice the short TTLs near the end of the chain: those records change often.

## Lab

```bash
export AWS_PROFILE=aws30 AWS_REGION=ap-south-1
source ../day-05-vpc-from-scratch/vpc-ids.env
cd day-07-route53-dns
```

### Step 1: Create the private zone

```bash
ZONE_ID=$(aws route53 create-hosted-zone --name aws30.internal \
  --caller-reference "aws30-$(date +%s)" \
  --vpc VPCRegion=$AWS_REGION,VPCId=$VPC_ID \
  --hosted-zone-config Comment="aws30 day 7",PrivateZone=true \
  --query HostedZone.Id --output text | cut -d/ -f3)
echo "ZONE_ID=$ZONE_ID" > zone-ids.env
```

The VPC must have DNS resolution and DNS hostnames enabled. Day 5's script turned on hostnames; resolution is on by default.

### Step 2: Apply records from a reviewed file

[records/initial.json](records/initial.json) creates:

- `db.aws30.internal` A record → `10.20.10.25`
- `api.aws30.internal` CNAME → `api-blue.aws30.internal`
- `api-blue` and `api-green` A records

```bash
aws route53 change-resource-record-sets --hosted-zone-id $ZONE_ID \
  --change-batch file://records/initial.json --query ChangeInfo.Status --output text
```

### Step 3: Shift traffic with weights

[records/weighted-release.json](records/weighted-release.json) replaces the `api` CNAME with two weighted records: 90 to blue, 10 to green. This is how a canary release works at the DNS level.

```bash
aws route53 change-resource-record-sets --hosted-zone-id $ZONE_ID \
  --change-batch file://records/weighted-release.json
```

### Step 4: Query from inside the VPC

Launch an instance in the VPC (Day 3 steps) and from a Session Manager shell:

```bash
dig +short db.aws30.internal
for i in $(seq 1 20); do dig +short api.aws30.internal | tail -1; done | sort | uniq -c
```

### Step 5: Test without an instance

Route 53 can answer as if it were a resolver:

```bash
aws route53 test-dns-answer --hosted-zone-id $ZONE_ID \
  --record-name db.aws30.internal --record-type A
```

## Verify

```text
10.20.10.25
     18 10.20.10.31
      2 10.20.10.32
```

Roughly 90/10 between blue (`.31`) and green (`.32`). Small samples vary.

## Cleanup

```bash
bash cleanup.sh
```

[cleanup.sh](cleanup.sh) deletes every record except the required SOA and NS, then deletes the zone. Route 53 refuses to delete a zone that still has other records.

## Troubleshooting

| Problem | Cause |
| --- | --- |
| `NXDOMAIN` inside the VPC | Zone not associated with this VPC, or `enableDnsSupport` off |
| `InvalidChangeBatch: ... already exists` | Use `UPSERT` instead of `CREATE`, or delete first |
| `HostedZoneNotEmpty` | Delete all non-SOA, non-NS records first |
| Old answer still returned | TTL caching. Wait for the TTL, or lower it before changes. |

## Production notes

- Point public names at ALBs and CloudFront with **alias** records, not CNAMEs: alias works at the zone apex and alias queries to AWS resources are free.
- Use health checks with failover routing for disaster recovery between regions.
- Lower TTLs a day before planned migrations, raise them after.
- Turn on Route 53 Resolver query logging to see which names your workloads resolve.
- Domains: enable registrar lock and DNSSEC signing for important public zones.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Route 53 developer guide](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/Welcome.html)
- [Choosing a routing policy](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/routing-policy.html)
- [Alias versus CNAME records](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/resource-record-sets-choosing-alias-non-alias.html)
- [Route 53 pricing](https://aws.amazon.com/route53/pricing/)

Previous: [Day 6](../day-06-vpc-security/README.md) · Next: [Day 8: S3](../day-08-s3-storage-and-security/README.md)
