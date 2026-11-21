# Capstone Runbook and Evidence Log

Copy this file into your own repository and fill it in as you build. It becomes the proof behind your resume bullets.

## Build log

| Step | Date | Command or link | Result and evidence |
| --- | --- | --- | --- |
| 1 Budget | | | |
| 2 Network | | | |
| 3 Security groups | | | |
| 4 Database | | | |
| 5 Image | | | |
| 6 Service | | | |
| 7 Async worker | | | |
| 8 Static assets | | | |
| 9 Pipeline | | | |
| 10 Observability | | | |
| 11 Audit and threats | | | |
| 12 Review | | | |
| 13 Teardown | | | |

## Tests to run and record

| Test | How | Expected | Observed |
| --- | --- | --- | --- |
| Kill a task | `aws ecs stop-task` on one task | No failed requests, replacement within 2 minutes | |
| Bad release | Deploy a tag that does not exist | Circuit breaker rolls back | |
| Poison message | Send a message the worker rejects | Lands in DLQ after 3 tries, alarm emails | |
| Restore | Point-in-time restore of RDS | New instance with data from 5 minutes ago | |
| Load | 5 minutes of traffic (for example `hey` or `k6`) | Tasks scale out, then back in | |
| Guardrail | Plan role tries `apply` | `AccessDenied` | |

## Numbers to keep for interviews

- Deployment time from merge to production:
- Requests per second at the load test peak, and p95 latency:
- Recovery time after killing a task:
- Cost for the build day, from Cost Explorer:

## Incident notes

Write down anything that broke, how you found it and how you fixed it. Interviewers value these stories most.

| What broke | How I found it | Root cause | Fix | What I would change |
| --- | --- | --- | --- | --- |
| | | | | |
