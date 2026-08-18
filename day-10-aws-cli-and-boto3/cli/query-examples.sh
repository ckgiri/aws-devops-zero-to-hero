#!/usr/bin/env bash
# query-examples.sh: AWS CLI --query (JMESPath) and output patterns worth memorising.
# Read-only. Run line by line, not as one script.
set -u

# Who am I, and which account?
aws sts get-caller-identity --query "[Account, Arn]" --output text

# Running instances as a table: ID, type, private IP, Name tag
aws ec2 describe-instances \
  --filters Name=instance-state-name,Values=running \
  --query "Reservations[].Instances[].[InstanceId, InstanceType, PrivateIpAddress, Tags[?Key=='Name']|[0].Value]" \
  --output table

# Server-side filter (--filters) versus client-side filter (--query)
aws ec2 describe-volumes --filters Name=status,Values=available --query "Volumes[].VolumeId"
aws ec2 describe-volumes --query "Volumes[?State=='available'].VolumeId"

# Count things
aws ec2 describe-security-groups --query "length(SecurityGroups)"

# Sort and pick: the newest Ubuntu 24.04 AMI from Canonical's account
aws ec2 describe-images --owners 099720109477 \
  --filters "Name=name,Values=ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*" \
  --query "sort_by(Images, &CreationDate)[-1].[ImageId, Name]" --output text

# Pagination: the CLI pages automatically; limit output with --max-items
aws s3api list-objects-v2 --bucket "<bucket>" --max-items 10 --query "Contents[].Key"

# Waiters: block until a state is reached
# aws ec2 wait instance-running --instance-ids <id>

# Dry run: check permissions without doing anything
aws ec2 run-instances --dry-run --image-id ami-12345678 --instance-type t3.micro 2>&1 | tail -1
