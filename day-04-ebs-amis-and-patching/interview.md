# Day 4 Interview Questions

<details>
<summary>1. Can you attach an EBS volume to an instance in another availability zone?</summary>

No. Volumes are zonal. Snapshot the volume, then create a new volume from the snapshot in the target zone.

</details>

<details>
<summary>2. Are EBS snapshots full copies?</summary>

The first is a full copy of used blocks. Later snapshots store only blocks changed since the previous one. Deleting one snapshot keeps the blocks that later snapshots still need, so each remaining snapshot can still restore a full volume.

</details>

<details>
<summary>3. What is the difference between gp3 and io2?</summary>

gp3 is general-purpose SSD with baseline performance and separately configurable IOPS and throughput, good for most workloads. io2 (Block Express) is provisioned-IOPS SSD for latency-sensitive databases needing very high, consistent IOPS and higher durability.

</details>

<details>
<summary>4. You deregistered an AMI. Why are you still paying?</summary>

Deregistering does not delete the snapshots behind it. Delete those snapshots separately.

</details>

<details>
<summary>5. How would you patch 300 Linux servers without SSH?</summary>

Systems Manager Patch Manager with a patch baseline and a maintenance window, targeting instances by tag, in waves (canary group first). Patch compliance is reported per instance. Better still, rebuild from a freshly patched AMI through an Auto Scaling instance refresh.

</details>

<details>
<summary>6. When would you use instance store instead of EBS?</summary>

For temporary data that can be lost: caches, scratch space, buffers, or replicated data stores that rebuild a node's data from peers. Instance store is fast but is wiped when the instance stops or fails.

</details>
