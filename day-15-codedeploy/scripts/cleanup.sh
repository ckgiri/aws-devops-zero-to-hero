#!/usr/bin/env bash
# Removes Day 15 resources. Keeps the artifact bucket (delete it with Day 14 cleanup).
set -euo pipefail

aws deploy delete-deployment-group --application-name aws30-app --deployment-group-name aws30-dg || true
aws deploy delete-application --application-name aws30-app || true

IDS="$(aws ec2 describe-instances \
  --filters Name=tag:Name,Values=aws30-deploy Name=instance-state-name,Values=pending,running,stopped \
  --query 'Reservations[].Instances[].InstanceId' --output text)"
if [ -n "$IDS" ]; then
  aws ec2 terminate-instances --instance-ids $IDS >/dev/null
  aws ec2 wait instance-terminated --instance-ids $IDS
fi

aws iam remove-role-from-instance-profile --instance-profile-name aws30-deploy-ec2 --role-name aws30-deploy-ec2 || true
aws iam delete-instance-profile --instance-profile-name aws30-deploy-ec2 || true
aws iam delete-role-policy --role-name aws30-deploy-ec2 --policy-name artifacts || true
aws iam detach-role-policy --role-name aws30-deploy-ec2 --policy-arn arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore || true
aws iam delete-role --role-name aws30-deploy-ec2 || true
aws iam detach-role-policy --role-name aws30-codedeploy --policy-arn arn:aws:iam::aws:policy/service-role/AWSCodeDeployRole || true
aws iam delete-role --role-name aws30-codedeploy || true
echo "Day 15 cleanup done."
