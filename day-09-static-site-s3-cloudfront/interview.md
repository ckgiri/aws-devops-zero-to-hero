# Day 9 Interview Questions

<details>
<summary>1. Why serve a static site through CloudFront instead of S3 website hosting?</summary>

S3 website endpoints only support HTTP and need a public bucket. CloudFront gives HTTPS with custom certificates, edge caching, compression, HTTP/2 and HTTP/3, WAF integration, and lets the bucket stay private through OAC.

</details>

<details>
<summary>2. OAC versus OAI?</summary>

Both let CloudFront read a private bucket. Origin Access Identity is the legacy method. Origin Access Control is recommended: it uses SigV4, supports SSE-KMS encrypted objects, all regions, and dynamic requests (PUT, DELETE).

</details>

<details>
<summary>3. Users see an old version after a deploy. What are your options?</summary>

Create an invalidation for the changed paths, or better, use versioned file names (content hashes) for assets with long cache times, and a short TTL for `index.html`. Invalidations beyond the monthly free number are billed per path.

</details>

<details>
<summary>4. Why must the ACM certificate for CloudFront be in us-east-1?</summary>

CloudFront is a global service whose configuration is managed from us-east-1, and it only reads certificates from ACM in that region, regardless of where the origin is.

</details>

<details>
<summary>5. What does the cache key contain, and why does it matter?</summary>

By default the URL path and host; a cache policy can add query strings, headers and cookies. Every extra element splits the cache into more variants and lowers the hit ratio. Include only what changes the response.

</details>
