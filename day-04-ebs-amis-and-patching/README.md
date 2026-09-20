# Day 4: EBS, AMIs, Snapshots and Patching

## Overview

An EC2 instance needs disks, and teams need a way to save, copy and rebuild servers. EBS gives instances network disks, snapshots back them up, and AMIs turn a configured server into a reusable template. Today you add a disk, back it up, build a golden image and check for missing patches. By the end you can rebuild a server from a known good copy in minutes.

## How it works

### Disks for your instances

An instance needs storage. **EBS** (Elastic Block Store) gives it disks, called volumes, that live on the network in the same Availability Zone. A volume keeps its data when the instance stops, and you can move it to another instance.

The everyday type is **gp3**. You pick its size, and if you need more speed, you raise its IOPS and throughput without buying a bigger disk.

### Snapshots: backups of a disk

A **snapshot** is a backup of a volume, stored in S3 across several zones. The first snapshot copies the whole disk. Later snapshots copy only the parts that changed, so they are quick and cheap.

To restore, you create a new volume from a snapshot. You can do that in any zone of the Region, which is also how you move data between zones.

### AMIs: templates for whole servers

An **AMI** (Amazon Machine Image) is a snapshot of a server's disks plus its launch settings. You can start any number of new servers from it.

Teams often build a **golden image**: they set up one server with all software and security settings, test it, and save it as an AMI. Every new server starts from that image, already configured and identical to the others.

### Patching without logging in

Servers need security updates. Logging in to each one does not scale. **Systems Manager** can run a command on many instances at once and report which ones are missing patches.

Many teams go one step further. Instead of patching running servers, they build a new golden image with the updates and replace the old servers with new ones.

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | One `t3.micro`, an 8 GB extra volume, one snapshot and one AMI for about an hour: a few cents | Day 3 (role `aws30-ec2-ssm`) |

### EBS volume types

| Type | Best for | Notes |
| --- | --- | --- |
| gp3 | Almost everything: boot disks, apps, small databases | 3,000 IOPS included; raise speed separately from size |
| io2 | Busy databases that need steady, high IOPS | Expensive; you pay for the IOPS you set |
| st1 | Big files read in order, such as logs | Cheap per GB, slow for random access |
| sc1 | Rarely used large data | Cheapest |

IOPS means input and output operations per second: how many small reads and writes the disk can handle. Throughput is how many megabytes per second it can move.

### Instance store and EBS

Some instance types also have **instance store**: disks physically inside the host. They are very fast but **lose all data** when the instance stops or fails. Use them only for temporary files and caches. EBS is the default because the data survives.

### Encryption

You can tick "encrypted" on any volume. Data at rest, snapshots and traffic between the instance and the disk are then encrypted with a KMS key (Day 28), with no change to your app. Turn on **EBS encryption by default** in each Region so you never forget.

### Try it: watch a disk appear inside Linux

Attach a new volume to a running instance (the lab does this), then open a Session Manager shell and look at the disks:

```bash
lsblk
```

Example output:

```text
NAME          MAJ:MIN RM SIZE RO TYPE MOUNTPOINTS
nvme0n1       259:0    0   8G  0 disk
└─nvme0n1p1   259:1    0   8G  0 part /
nvme1n1       259:2    0  10G  0 disk
```

`nvme1n1` is your new 10 GB disk. It has no file system and is not mounted yet, so Linux cannot store files on it. These commands prepare it:

```bash
sudo mkfs -t xfs /dev/nvme1n1        # create a file system (erases the disk)
sudo mkdir /data
sudo mount /dev/nvme1n1 /data        # attach it to a folder
df -h /data                          # shows about 10G free
```

To mount it again automatically after a reboot, add it to `/etc/fstab`. The lab's script does this using the disk's UUID, which stays the same even if the device name changes.

### Common beginner mistakes

- Running `mkfs` on a disk that already has data. It erases everything.
- Terminating an instance and forgetting extra volumes that were not set to delete with it.
- Keeping hundreds of old snapshots. Use Data Lifecycle Manager or AWS Backup to delete old ones.
- Trying to attach a volume to an instance in a different Availability Zone. Copy it through a snapshot instead.

## What you will build

- An extra EBS volume, formatted and mounted on the instance.
- A snapshot of that volume, restored into a new volume.
- A custom AMI (a "golden image") from the instance.
- A patch scan with Systems Manager Run Command, no SSH.

```mermaid
flowchart LR
    I[Instance] --- R[(Root volume gp3)]
    I --- D[(Data volume gp3 8 GB)]
    D -->|create-snapshot| S[Snapshot in S3-backed storage]
    S -->|create-volume| D2[(Restored volume)]
    I -->|create-image| AMI[Custom AMI]
    AMI -->|run-instances| I2[Identical new instance]
```

## Why it matters

Servers fail, get patched and get rebuilt. Snapshots are how you back up and copy disks. AMIs are how every new server starts identical. Patching without logging in is how teams keep hundreds of servers current.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| EBS volume | A network disk in one availability zone |
| gp3 | Default general-purpose SSD. You set IOPS and throughput separately from size. |
| Snapshot | Point-in-time, incremental backup of a volume, stored regionally |
| AMI | Snapshots of the volumes plus launch settings |
| Instance store | Fast disks physically attached to the host. Data is lost on stop. |
| Run Command | Systems Manager feature that runs a document (script) on many instances |
| Patch baseline | Rules for which patches are approved, used by Patch Manager |

## Lab

```bash
export AWS_PROFILE=aws30 AWS_REGION=ap-south-1
```

### Step 1: Launch an instance

Reuse the Day 3 role. If you cleaned it up, run Day 3 Step 1 again.

```bash
AMI_ID=$(aws ssm get-parameter \
  --name /aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id \
  --query Parameter.Value --output text)
INSTANCE_ID=$(aws ec2 run-instances --image-id $AMI_ID --instance-type t3.micro \
  --iam-instance-profile Name=aws30-ec2-ssm --metadata-options HttpTokens=required \
  --tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=aws30-day04},{Key=project,Value=aws-30-days}]' \
  --query "Instances[0].InstanceId" --output text)
aws ec2 wait instance-status-ok --instance-ids $INSTANCE_ID
AZ=$(aws ec2 describe-instances --instance-ids $INSTANCE_ID \
  --query "Reservations[0].Instances[0].Placement.AvailabilityZone" --output text)
```

### Step 2: Create and attach a data volume

A volume must be in the same zone as the instance.

```bash
VOL_ID=$(aws ec2 create-volume --availability-zone $AZ --size 8 --volume-type gp3 --encrypted \
  --tag-specifications 'ResourceType=volume,Tags=[{Key=project,Value=aws-30-days}]' \
  --query VolumeId --output text)
aws ec2 wait volume-available --volume-ids $VOL_ID
aws ec2 attach-volume --volume-id $VOL_ID --instance-id $INSTANCE_ID --device /dev/sdf
```

### Step 3: Format and mount it, with Run Command

[scripts/mount-data-volume.sh](scripts/mount-data-volume.sh) finds the new disk, formats it only if empty, mounts it at `/data` and adds it to `/etc/fstab` by UUID.

```bash
CMD_ID=$(aws ssm send-command --instance-ids $INSTANCE_ID \
  --document-name AWS-RunShellScript \
  --parameters commands="$(python3 -c 'import json,sys; print(json.dumps(open(sys.argv[1]).read().splitlines()))' scripts/mount-data-volume.sh)" \
  --query Command.CommandId --output text)
sleep 15
aws ssm get-command-invocation --command-id $CMD_ID --instance-id $INSTANCE_ID \
  --query StandardOutputContent --output text
```

### Step 4: Snapshot and restore

```bash
SNAP_ID=$(aws ec2 create-snapshot --volume-id $VOL_ID --description "aws30 day04" \
  --tag-specifications 'ResourceType=snapshot,Tags=[{Key=project,Value=aws-30-days}]' \
  --query SnapshotId --output text)
aws ec2 wait snapshot-completed --snapshot-ids $SNAP_ID

RESTORED_ID=$(aws ec2 create-volume --availability-zone $AZ --snapshot-id $SNAP_ID --volume-type gp3 \
  --tag-specifications 'ResourceType=volume,Tags=[{Key=project,Value=aws-30-days}]' \
  --query VolumeId --output text)
```

To restore in another zone, use the same snapshot with a different `--availability-zone`. Snapshots are regional; volumes are zonal.

### Step 5: Create an AMI

```bash
NEW_AMI=$(aws ec2 create-image --instance-id $INSTANCE_ID --name "aws30-day04-$(date +%Y%m%d%H%M)" \
  --no-reboot --tag-specifications 'ResourceType=image,Tags=[{Key=project,Value=aws-30-days}]' \
  --query ImageId --output text)
aws ec2 wait image-available --image-ids $NEW_AMI
```

`--no-reboot` is faster but the file system may not be consistent. For production images, allow the reboot or build with Image Builder.

### Step 6: Patch scan without logging in

```bash
aws ssm send-command --instance-ids $INSTANCE_ID --document-name AWS-RunPatchBaseline \
  --parameters Operation=Scan --query Command.CommandId --output text
sleep 60
aws ssm describe-instance-patch-states --instance-ids $INSTANCE_ID \
  --query "InstancePatchStates[0].[InstalledCount,MissingCount,FailedCount]" --output text
```

## Verify

```text
Filesystem      Size  Used Avail Use% Mounted on
/dev/nvme1n1    7.8G   24K  7.4G   1% /data
```

The patch state prints three numbers: installed, missing and failed patches. A fresh image usually shows a few missing.

## Cleanup

Run [cleanup.sh](cleanup.sh). It deregisters the AMI, deletes its snapshots, deletes the two volumes and the lab snapshot, and terminates the instance. AMIs keep their snapshots after deregistration unless you delete them, which is a common source of leftover cost.

## Troubleshooting

| Problem | Fix |
| --- | --- |
| `InvalidVolume.ZoneMismatch` | Create the volume in the instance's zone |
| Disk not found in the script | On Nitro instances `/dev/sdf` appears as `/dev/nvme1n1`. The script finds it by size and empty state. |
| Run Command `Undeliverable` | Instance not registered with SSM. Check role and outbound HTTPS. |
| Instance fails to boot after editing fstab | Always use `nofail` in fstab for data disks, as the script does |

## Production notes

- Use Amazon Data Lifecycle Manager or AWS Backup for scheduled snapshots and retention, not hand-made ones.
- Enable EBS encryption by default for the account: `aws ec2 enable-ebs-encryption-by-default`.
- Use Patch Manager with maintenance windows to install patches on a schedule, in waves.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [Amazon EBS user guide](https://docs.aws.amazon.com/ebs/latest/userguide/what-is-ebs.html)
- [Create an AMI](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/creating-an-ami-ebs.html)
- [Patch Manager](https://docs.aws.amazon.com/systems-manager/latest/userguide/patch-manager.html)

Previous: [Day 3](../day-03-ec2-fundamentals/README.md) · Next: [Day 5: VPC from scratch](../day-05-vpc-from-scratch/README.md)
