# Day 8: S3 Storage and Security

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | A few small objects: fractions of a cent, usually inside free tier | Day 1 |

## What you will build

A bucket set up the way security teams expect: public access blocked, versioning on, encryption by default, HTTPS-only access enforced by bucket policy, and a lifecycle rule that moves old data to cheaper storage and expires it.

```mermaid
flowchart TB
    U[User or app with IAM permission] -->|HTTPS only| B[(aws30-day08 bucket)]
    X[Anonymous or plain HTTP] -.->|denied| B
    B --> V[Versioning: old versions kept]
    B --> L[Lifecycle: logs/ to Standard-IA after 30 days, delete after 365]
    B --> E[Default encryption SSE-S3]
```

## Why it matters

S3 holds backups, logs, website assets, build artifacts, Terraform state and data lakes. Public bucket mistakes have exposed millions of records. A few settings prevent almost all of them, and lifecycle rules stop storage bills from growing forever.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Bucket | Top-level container; name unique across all AWS accounts |
| Object and key | A file and its full name, such as `logs/2026/07/app.log` |
| Block Public Access | Four switches that override any policy or ACL trying to make data public |
| Object Ownership: bucket owner enforced | ACLs disabled; the bucket owner owns every object. The default for new buckets. |
| Bucket policy | Resource-based JSON policy on the bucket |
| Versioning | Keeps every version; a delete adds a "delete marker" |
| Storage class | Price and access trade-off: Standard, Standard-IA, Intelligent-Tiering, Glacier classes |
| Presigned URL | A time-limited link to one private object |

## Lab

```bash
export AWS_PROFILE=aws30 AWS_REGION=ap-south-1
cd day-08-s3-storage-and-security
bash create-bucket.sh
```

[create-bucket.sh](create-bucket.sh) does five things and saves the bucket name to `bucket-ids.env`:

1. Creates `aws30-day08-<account-id>-<random>` in your region.
2. Confirms Block Public Access is on for the bucket.
3. Enables versioning.
4. Sets default encryption to SSE-S3 with S3 Bucket Keys.
5. Applies [policies/deny-insecure-transport.json](policies/deny-insecure-transport.json) and [lifecycle.json](lifecycle.json).

### Try the controls

```bash
source bucket-ids.env

# Upload twice: versioning keeps both
echo "v1" > note.txt && aws s3 cp note.txt s3://$BUCKET/note.txt
echo "v2" > note.txt && aws s3 cp note.txt s3://$BUCKET/note.txt
aws s3api list-object-versions --bucket $BUCKET --prefix note.txt \
  --query "Versions[].[VersionId,IsLatest]" --output text

# Delete, then recover by removing the delete marker
aws s3 rm s3://$BUCKET/note.txt
MARKER=$(aws s3api list-object-versions --bucket $BUCKET --prefix note.txt \
  --query "DeleteMarkers[0].VersionId" --output text)
aws s3api delete-object --bucket $BUCKET --key note.txt --version-id $MARKER
aws s3 cp s3://$BUCKET/note.txt -        # prints v2 again

# Anonymous access is refused
curl -s -o /dev/null -w "%{http_code}\n" https://$BUCKET.s3.$AWS_REGION.amazonaws.com/note.txt

# Share one object for 5 minutes
aws s3 presign s3://$BUCKET/note.txt --expires-in 300
```

### Try to make it public (and fail)

```bash
aws s3api put-bucket-policy --bucket $BUCKET --policy "{
  \"Version\":\"2012-10-17\",
  \"Statement\":[{\"Effect\":\"Allow\",\"Principal\":\"*\",\"Action\":\"s3:GetObject\",\"Resource\":\"arn:aws:s3:::$BUCKET/*\"}]}"
```

The call fails with `AccessDenied` because Block Public Access stops public policies. That is the point.

## Verify

```text
3LgExampleVersionIdv2   True
uQyExampleVersionIdv1   False
v2
403
https://aws30-day08-....s3.ap-south-1.amazonaws.com/note.txt?X-Amz-Algorithm=...&X-Amz-Expires=300...
```

## Cleanup

```bash
bash cleanup.sh
```

A versioned bucket cannot be deleted until every version and delete marker is gone. [cleanup.sh](cleanup.sh) removes them in batches of 1,000, then deletes the bucket.

## Troubleshooting

| Problem | Cause |
| --- | --- |
| `BucketAlreadyExists` | Name taken by someone else in the world. The script adds a random suffix. |
| `IllegalLocationConstraintException` | Outside `us-east-1` you must pass a `LocationConstraint`. The script does. |
| Upload works, download `AccessDenied` from another role | That role lacks `s3:GetObject`, or a KMS key policy blocks it when using SSE-KMS |
| `BucketNotEmpty` on delete | Old versions remain. Use the cleanup script. |

## Production notes

- Turn on Block Public Access at the **account** level: `aws s3control put-public-access-block`.
- Use SSE-KMS with a customer managed key when you need key-level access control and audit (Day 28).
- Add MFA delete or S3 Object Lock for backups that must not be deleted (ransomware protection).
- Replicate critical buckets to another region with Cross-Region Replication.
- For website hosting, keep the bucket private and serve it through CloudFront (Day 9).

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Security best practices for Amazon S3](https://docs.aws.amazon.com/AmazonS3/latest/userguide/security-best-practices.html)
- [Blocking public access](https://docs.aws.amazon.com/AmazonS3/latest/userguide/access-control-block-public-access.html)
- [Lifecycle configuration](https://docs.aws.amazon.com/AmazonS3/latest/userguide/object-lifecycle-mgmt.html)
- [Storage classes](https://aws.amazon.com/s3/storage-classes/)

Previous: [Day 7](../day-07-route53-dns/README.md) · Next: [Day 9: Static site with CloudFront](../day-09-static-site-s3-cloudfront/README.md)
