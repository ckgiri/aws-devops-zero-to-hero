# Cost and Cleanup Rules

AWS is not free. The free tier and new-account credits cover most labs in this course, but only if you delete resources when you finish.

## Rules for every lab

1. **Set a budget on Day 1** before creating anything. Five US dollars a month is enough for this course if you clean up.
2. **Read the cost box** at the top of each day. It says what is billed and roughly how.
3. **Tag everything** with `project=aws-30-days`. Cleanup scripts and Cost Explorer use the tag.
4. **Run the cleanup section the same day.** Do not leave labs running overnight.
5. **Check the region.** Resources in a region you forgot keep billing. This course uses `ap-south-1` (Mumbai) in examples; change `AWS_REGION` to your nearest region.

## Resources that bill while idle

| Resource | Why it surprises people |
| --- | --- |
| NAT gateway | Hourly charge, even with no traffic |
| Application Load Balancer | Hourly charge, even with no targets |
| RDS instance | Hourly charge; stopped instances restart after 7 days |
| EKS cluster | Hourly control plane charge, plus nodes |
| Public IPv4 address | Hourly charge, including when attached |
| EBS volumes and snapshots | Charged until deleted, even if the instance is gone |
| Elastic IP not attached | Hourly charge |

## Find anything you left behind

```bash
# Every resource tagged for this course, in the current region
aws resourcegroupstaggingapi get-resources \
  --tag-filters Key=project,Values=aws-30-days \
  --query "ResourceTagMappingList[].ResourceARN" --output text
```

The Tag Editor in the console can search all regions at once: Resource Groups and Tag Editor, then Tag Editor, then "All regions".

## If you get a surprise bill

1. Open Billing, then Bills, and find the service and region.
2. Delete the resource.
3. Open a support case under "Account and billing". AWS often helps first-time learners with honest mistakes. It is not guaranteed.
