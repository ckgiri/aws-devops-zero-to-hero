#!/usr/bin/env bash
# Lists common sources of waste in the current Region. Read-only: it deletes nothing.
set -euo pipefail

echo "== Unattached EBS volumes (billed while unused)"
aws ec2 describe-volumes --filters Name=status,Values=available \
  --query 'Volumes[].[VolumeId,Size,VolumeType,CreateTime]' --output table

echo "== gp2 volumes (gp3 is about 20% cheaper)"
aws ec2 describe-volumes --filters Name=volume-type,Values=gp2 \
  --query 'Volumes[].[VolumeId,Size]' --output table

echo "== Elastic IPs not attached (and every public IPv4 costs \$0.005 per hour)"
aws ec2 describe-addresses --query 'Addresses[?AssociationId==null].[PublicIp,AllocationId]' --output table

echo "== Stopped instances (their EBS volumes still cost money)"
aws ec2 describe-instances --filters Name=instance-state-name,Values=stopped \
  --query 'Reservations[].Instances[].[InstanceId,InstanceType,Tags[?Key==`Name`]|[0].Value]' --output table

echo "== Snapshots older than 90 days"
CUTOFF="$(date -u -d '-90 days' +%F)"
aws ec2 describe-snapshots --owner-ids self \
  --query "Snapshots[?StartTime<'${CUTOFF}'].[SnapshotId,VolumeSize,StartTime]" --output table

echo "== NAT gateways (about \$32 a month each plus data)"
aws ec2 describe-nat-gateways --filter Name=state,Values=available \
  --query 'NatGateways[].[NatGatewayId,VpcId]' --output table

echo "== Load balancers"
aws elbv2 describe-load-balancers --query 'LoadBalancers[].[LoadBalancerName,Type,CreatedTime]' --output table

echo "== Log groups that never expire"
aws logs describe-log-groups --query 'logGroups[?retentionInDays==null].[logGroupName,storedBytes]' --output table

echo "== Leftover aws30 resources by tag"
aws resourcegroupstaggingapi get-resources --tag-filters Key=project,Values=aws-30-days \
  --query 'ResourceTagMappingList[].ResourceARN' --output table
