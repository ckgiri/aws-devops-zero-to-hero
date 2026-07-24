# Day 3 Interview Questions

<details>
<summary>1. What is the difference between stopping and terminating an instance?</summary>

Stopping shuts it down and keeps the EBS root volume, so you can start it again; you pay for storage but not compute. Terminating deletes the instance, and by default its root volume. Instance store data is lost in both cases.

</details>

<details>
<summary>2. Why require IMDSv2?</summary>

IMDSv2 needs a session token obtained with a PUT request, and the token response has a hop limit. This blocks many server-side request forgery (SSRF) attacks that tricked an app into fetching role credentials from the metadata service with a simple GET.

</details>

<details>
<summary>3. How do you get a shell on an instance without opening port 22?</summary>

Systems Manager Session Manager. The instance needs the SSM agent, a role with `AmazonSSMManagedInstanceCore`, and outbound HTTPS to the SSM endpoints (internet route or VPC endpoints). Sessions are authorized by IAM and can be logged.

</details>

<details>
<summary>4. User data did not run. How do you debug it?</summary>

Check `/var/log/cloud-init-output.log` on the instance. Remember user data runs only on first boot by default, must start with a shebang (or cloud-config), and is limited to 16 KB before base64 encoding.

</details>

<details>
<summary>5. What do T-family "burstable" instances mean?</summary>

They earn CPU credits while below a baseline and spend them to burst above it. In standard mode they are throttled to the baseline when credits run out; in unlimited mode they keep bursting and you pay for the extra. Good for spiky, mostly idle workloads.

</details>

<details>
<summary>6. Name the EC2 purchase options.</summary>

On-Demand, Savings Plans, Reserved Instances, Spot Instances, Dedicated Hosts and Dedicated Instances, plus Capacity Reservations to guarantee capacity in a zone.

</details>
