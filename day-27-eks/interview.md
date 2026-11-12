# Day 27 Interview Questions: EKS and Kubernetes

<details>
<summary>1. What is the difference between readiness and liveness probes?</summary>

A failing readiness probe removes the pod from Service endpoints without restarting it. A failing liveness probe restarts the container. Wrong liveness probes cause restart loops under load.

</details>

<details>
<summary>2. A pod is stuck in Pending. How do you debug it?</summary>

`kubectl describe pod` and read the events: not enough CPU or memory, no matching node selector or taint toleration, an unbound volume, or nodes still starting.

</details>

<details>
<summary>3. How do pods get AWS permissions safely?</summary>

EKS Pod Identity (or IRSA) maps a Kubernetes service account to an IAM role, so only pods using that account get the permissions instead of every pod on the node.

</details>

<details>
<summary>4. What do requests and limits do?</summary>

The scheduler places pods using requests. Memory limits kill containers that exceed them (OOMKilled). CPU limits throttle; many teams set CPU requests and memory limits only.

</details>

<details>
<summary>5. Managed node groups, Karpenter, Fargate or Auto Mode?</summary>

Managed node groups give you control of instance types. Karpenter provisions right-sized nodes fast. Fargate runs each pod on isolated capacity. Auto Mode has AWS run Karpenter-style provisioning plus load balancing and storage for you.

</details>

<details>
<summary>6. How do you avoid downtime during node maintenance?</summary>

Run at least two replicas spread across zones, set a PodDisruptionBudget, and use readiness probes so drained pods stop receiving traffic before they stop.

</details>
