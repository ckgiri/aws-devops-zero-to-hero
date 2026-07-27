#!/usr/bin/env bash
# cleanup.sh: delete everything Day 4 created. Safe to run more than once.
set -u

# 1. AMIs and their snapshots
for ami in $(aws ec2 describe-images --owners self --filters "Name=name,Values=aws30-day04-*" \
             --query "Images[].ImageId" --output text); do
  snaps=$(aws ec2 describe-images --image-ids "$ami" \
          --query "Images[0].BlockDeviceMappings[].Ebs.SnapshotId" --output text)
  echo "Deregistering $ami"
  aws ec2 deregister-image --image-id "$ami"
  for s in $snaps; do aws ec2 delete-snapshot --snapshot-id "$s" && echo "Deleted $s"; done
done

# 2. Instance
ids=$(aws ec2 describe-instances --filters Name=tag:Name,Values=aws30-day04 \
      Name=instance-state-name,Values=pending,running,stopping,stopped \
      --query "Reservations[].Instances[].InstanceId" --output text)
if [ -n "$ids" ]; then
  aws ec2 terminate-instances --instance-ids $ids >/dev/null
  aws ec2 wait instance-terminated --instance-ids $ids
  echo "Terminated $ids"
fi

# 3. Leftover volumes and snapshots tagged for the course
for v in $(aws ec2 describe-volumes --filters Name=tag:project,Values=aws-30-days Name=status,Values=available \
           --query "Volumes[].VolumeId" --output text); do
  aws ec2 delete-volume --volume-id "$v" && echo "Deleted $v"
done
for s in $(aws ec2 describe-snapshots --owner-ids self --filters Name=description,Values="aws30 day04" \
           --query "Snapshots[].SnapshotId" --output text); do
  aws ec2 delete-snapshot --snapshot-id "$s" && echo "Deleted $s"
done
echo "Day 4 cleanup done."
