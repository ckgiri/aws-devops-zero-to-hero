# Day 8 Interview Questions

<details>
<summary>1. How do you make sure no bucket in an account can become public?</summary>

Turn on all four S3 Block Public Access settings at the account level, keep Object Ownership on "bucket owner enforced" (ACLs disabled), and use an SCP to deny changing those settings. AWS Config rules or Security Hub then alert on drift.

</details>

<details>
<summary>2. How do you enforce HTTPS for S3 access?</summary>

A bucket policy that denies all `s3:*` actions when `aws:SecureTransport` is `false`.

</details>

<details>
<summary>3. What happens when you delete an object in a versioned bucket?</summary>

S3 adds a delete marker as the current version. Older versions stay and keep costing money. Removing the delete marker restores the object. Permanently deleting requires deleting specific version IDs.

</details>

<details>
<summary>4. SSE-S3 versus SSE-KMS?</summary>

Both encrypt at rest. SSE-S3 uses keys fully managed by S3. SSE-KMS uses a KMS key, so key policies add another access check, every use is logged in CloudTrail, and you can disable the key. SSE-KMS adds KMS request costs, reduced by S3 Bucket Keys.

</details>

<details>
<summary>5. How do you give a customer temporary access to one private file?</summary>

Generate a presigned URL with a short expiry. The URL carries a signature from credentials that have `s3:GetObject`; it stops working when it expires or when those credentials expire, whichever is first.

</details>

<details>
<summary>6. Your S3 bill keeps growing though the app deletes old files. Why?</summary>

Likely versioning keeps noncurrent versions, or incomplete multipart uploads are stored. Add lifecycle rules for `NoncurrentVersionExpiration` and `AbortIncompleteMultipartUpload`, and check S3 Storage Lens for which prefixes grow.

</details>
