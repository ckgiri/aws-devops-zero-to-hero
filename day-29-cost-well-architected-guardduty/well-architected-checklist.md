# Well-Architected Checklist for the aws30 Workloads

Use this to review the capstone (Day 30) or any workload. Each line links to the day that taught it.

## Operational excellence

- [ ] All infrastructure is code (CloudFormation Day 11, Terraform Day 12) and changes go through pull requests (Day 17).
- [ ] Deployments are automated with rollback (Days 15, 16, 26).
- [ ] Dashboards and alarms exist for user-facing symptoms (Day 18).
- [ ] Every lab and environment has a tested cleanup or teardown.

## Security

- [ ] No root use and no long-lived access keys; people use Identity Center (Day 1), CI uses OIDC (Day 13).
- [ ] IAM policies are least privilege (Day 2).
- [ ] Instances use IMDSv2 and Session Manager, port 22 closed (Day 3).
- [ ] Data encrypted at rest and in transit (Days 8, 21, 28).
- [ ] Secrets live in Secrets Manager or Parameter Store (Day 28).
- [ ] CloudTrail, Config and GuardDuty are on (Days 19, 29).

## Reliability

- [ ] Resources span at least two Availability Zones (Days 5, 20, 26).
- [ ] Health checks replace failed instances or tasks (Days 20, 26).
- [ ] Backups and point-in-time restore are tested (Days 21, 22).
- [ ] Queues with DLQs decouple components (Day 24).

## Performance efficiency

- [ ] Auto scaling follows demand (Days 20, 26, 27).
- [ ] Static content is served from CloudFront (Day 9).
- [ ] Graviton (arm64) is used where the code allows (Day 23).

## Cost optimization

- [ ] A budget with alerts exists (Days 1, 29).
- [ ] Resources carry a `project=aws-30-days` tag for cost reports (Day 29).
- [ ] `find-waste.sh` shows no unattached volumes, idle IPs or forgotten NAT gateways.
- [ ] Log groups have retention; S3 has lifecycle rules (Days 8, 18).

## Sustainability

- [ ] Idle capacity scales in or to zero (serverless Day 23, scale-in Days 20 and 26).
- [ ] Data is expired when no longer needed (lifecycle rules, TTL on Day 22).
