# Day 9: Static Website With a Private S3 Bucket and CloudFront

## Overview

A static website is just files: HTML, CSS, images and scripts. S3 can hold them and CloudFront, AWS's content delivery network, serves them fast from locations near your users. Today you publish a site over HTTPS while the bucket stays private. By the end you understand caching, origins and why only CloudFront may read the bucket.

Older tutorials turn on "static website hosting" and make the bucket public. That gives you HTTP only, no caching at the edge, and a public bucket. The CloudFront and OAC pattern is what production sites use: HTTPS, global caching, a private origin, and one place to add a WAF and custom domain later.

## How it works

### Why a CDN

Your S3 bucket lives in one Region. A visitor on the other side of the world waits for every file to cross oceans. A **content delivery network (CDN)** keeps copies of your files in many cities so each visitor gets them from nearby.

CloudFront has more than 600 locations. The first request in a city fetches the file from S3 and keeps a copy. Later visitors get the copy, which is faster for them and cheaper for you.

### The parts of a distribution

| Part | Meaning | In this lab |
| --- | --- | --- |
| Distribution | Your CloudFront setup with its own domain | `d123abc.cloudfront.net` |
| Origin | Where files come from | The private S3 bucket |
| Cache behavior | Rules per path: which origin, which cache policy, HTTP or HTTPS | Default `*` behavior |
| Cache policy | How long to keep files and what makes them different | `CachingOptimized` |
| Default root object | File served for `/` | `index.html` |

### What happens on a request

```text
Visitor → nearest edge location
   cached and fresh?  yes → return it (a "hit")
                      no  → fetch from S3 through OAC, store it, return it (a "miss")
```

The response header `x-cache` tells you which happened: `Hit from cloudfront` or `Miss from cloudfront`.

### Keeping the bucket private with OAC

If the bucket is public, people can skip CloudFront and read it directly. **Origin Access Control (OAC)** lets CloudFront sign its requests to S3. The bucket policy then allows only your distribution:

```json
{
  "Effect": "Allow",
  "Principal": { "Service": "cloudfront.amazonaws.com" },
  "Action": "s3:GetObject",
  "Resource": "arn:aws:s3:::aws30-site-111122223333/*",
  "Condition": { "StringEquals": { "AWS:SourceArn": "arn:aws:cloudfront::111122223333:distribution/E1ABCDEF" } }
}
```

The bucket keeps Block Public Access turned on. CloudFront is the only way in.

### Updating the site

Edges keep old copies until they expire. After a deploy you can:

- **Invalidate** paths such as `/index.html` or `/*` so edges fetch fresh copies (the first 1,000 paths a month are free).
- Or use file names with a version or hash, such as `app.3f9c.js`, so new files never clash with cached ones. This is what most build tools do.

### Try it: watch the cache work

After the lab deploys the site:

```bash
URL=https://d123abc.cloudfront.net
curl -sI $URL | grep -i -E "x-cache|age|content-type"
curl -sI $URL | grep -i -E "x-cache|age|content-type"
```

The first call often shows `Miss from cloudfront`. The second shows `Hit from cloudfront` and an `age` header counting seconds since the copy was stored. Now try the bucket directly:

```bash
curl -sI https://aws30-site-<account-id>.s3.amazonaws.com/index.html | head -1
```

You get `403 Forbidden`. The bucket is private, as intended.

### Key terms

| Term | Plain meaning |
| --- | --- |
| Distribution | A CloudFront configuration with its own `*.cloudfront.net` name |
| Origin | Where CloudFront fetches content: here, the S3 bucket's REST endpoint |
| Edge location | A CloudFront site near users that caches responses |
| OAC | Origin Access Control: CloudFront signs requests to S3, and the bucket policy trusts only that distribution |
| Cache policy | What makes a cache key and how long objects stay cached |
| Invalidation | Removing cached copies so the next request fetches fresh content |
| Default root object | The file served for `/`, usually `index.html` |

### Common beginner mistakes

- Using the S3 *website* endpoint as the origin. It cannot work with OAC; use the bucket's REST endpoint.
- Forgetting to invalidate and wondering why the old page still shows.
- Requesting the ACM certificate in a Region other than `us-east-1`.
- Expecting changes to appear instantly. A new distribution takes a few minutes to deploy.

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours (CloudFront deploys take 5 to 15 minutes) | CloudFront has an always-free monthly allowance that covers this lab; S3 storage is a fraction of a cent | Day 8 |

## What you will build

A website served over HTTPS from CloudFront's global edge network, with the S3 bucket kept **private**. Only CloudFront can read it, through Origin Access Control (OAC).

```mermaid
flowchart LR
    U[Visitor] -->|HTTPS| CF[CloudFront distribution<br/>d123.cloudfront.net]
    CF -->|"SigV4 signed request (OAC)"| S3[(Private S3 bucket)]
    U -.->|direct S3 URL: 403| S3
```

## Lab

```bash
export AWS_PROFILE=aws30 AWS_REGION=ap-south-1
cd day-09-static-site-s3-cloudfront
bash deploy.sh
```

[deploy.sh](deploy.sh) runs these steps:

1. Creates a private bucket and uploads [site/](site/) with correct content types.
2. Creates an Origin Access Control that signs requests with SigV4.
3. Creates a distribution from [distribution-config.json](distribution-config.json): HTTPS redirect, the AWS managed `CachingOptimized` policy, `index.html` as root object, `404.html` for missing pages, HTTP/2 and HTTP/3, price class 100 (cheapest edge set).
4. Applies [policies/bucket-policy-oac.json](policies/bucket-policy-oac.json): only `cloudfront.amazonaws.com`, and only when the source ARN is this distribution.
5. Waits for the deployment and prints the URL.

### Update the site

```bash
source site-ids.env
sed -i 's/Version 1/Version 2/' site/index.html
aws s3 cp site/index.html s3://$BUCKET/index.html --content-type text/html
curl -s https://$DOMAIN | grep Version          # may still say Version 1 (cached)
aws cloudfront create-invalidation --distribution-id $DIST_ID --paths "/index.html"
sleep 60 && curl -s https://$DOMAIN | grep Version
```

## Verify

```bash
curl -sI https://$DOMAIN | grep -iE "^(HTTP|x-cache|via)"
curl -s -o /dev/null -w "%{http_code}\n" https://$DOMAIN/missing-page
curl -s -o /dev/null -w "%{http_code}\n" https://$BUCKET.s3.$AWS_REGION.amazonaws.com/index.html
```

```text
HTTP/2 200
x-cache: Hit from cloudfront
via: 1.1 abc123example.cloudfront.net (CloudFront)
404
403
```

- `Hit from cloudfront`: served from the edge cache (the first request shows `Miss`).
- `404` with your custom error page.
- `403` on the direct S3 URL: the bucket is private.

## Cleanup

```bash
bash cleanup.sh
```

CloudFront must be **disabled** and fully deployed before it can be deleted, which takes several minutes. [cleanup.sh](cleanup.sh) disables it, waits, deletes it with the required ETag, deletes the OAC, then empties and deletes the bucket.

## Troubleshooting

| Problem | Cause |
| --- | --- |
| `AccessDenied` XML from CloudFront | Bucket policy missing, wrong distribution ARN, or origin uses the S3 *website* endpoint instead of the REST endpoint |
| Browser downloads `index.html` instead of showing it | Wrong `Content-Type`; upload with `--content-type text/html` |
| Old content after upload | Cached at the edge. Invalidate, or use versioned file names. |
| Delete fails with `DistributionNotDisabled` | Wait for the disable to finish deploying |

## Production notes

- Add a custom domain: request a certificate in ACM **in us-east-1** (required for CloudFront), add it as an alternate domain name, and point a Route 53 alias record at the distribution.
- Attach AWS WAF for rate limiting and common attack rules.
- Use long cache times for files with content hashes in their names (`app.3f9a.js`) and short ones for `index.html`.
- Add security response headers with a response headers policy.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Restricting access to an S3 origin with OAC](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-restricting-access-to-s3.html)
- [Managed cache policies](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/using-managed-cache-policies.html)
- [CloudFront pricing](https://aws.amazon.com/cloudfront/pricing/)

Previous: [Day 8](../day-08-s3-storage-and-security/README.md) · Next: [Day 10: AWS CLI and Python boto3](../day-10-aws-cli-and-boto3/README.md)
