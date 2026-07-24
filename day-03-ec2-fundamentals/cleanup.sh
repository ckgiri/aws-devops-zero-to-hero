#!/usr/bin/env bash
# cleanup.sh: delete everything Day 3 created. Safe to run more than once.
set -u

ids=$(aws ec2 describe-instances \
  --filters Name=tag:Name,Values=aws30-web Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query "Reservations[].Instances[].InstanceId" --output text)
if [ -n "$ids" ]; then
  echo "Terminating: $ids"
  aws ec2 terminate-instances --instance-ids $ids >/dev/null
  aws ec2 wait instance-terminated --instance-ids $ids
fi

sg=$(aws ec2 describe-security-groups --filters Name=group-name,Values=aws30-web \
  --query "SecurityGroups[0].GroupId" --output text 2>/dev/null)
if [ -n "$sg" ] && [ "$sg" != "None" ]; then
  echo "Deleting security group $sg"
  aws ec2 delete-security-group --group-id "$sg"
fi

if [ "${KEEP_ROLE:-no}" != "yes" ]; then
  aws iam remove-role-from-instance-profile --instance-profile-name aws30-ec2-ssm --role-name aws30-ec2-ssm 2>/dev/null
  aws iam delete-instance-profile --instance-profile-name aws30-ec2-ssm 2>/dev/null
  aws iam detach-role-policy --role-name aws30-ec2-ssm \
    --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore 2>/dev/null
  aws iam delete-role --role-name aws30-ec2-ssm 2>/dev/null && echo "Deleted role aws30-ec2-ssm"
fi
echo "Day 3 cleanup done."
