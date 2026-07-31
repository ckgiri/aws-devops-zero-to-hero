#!/usr/bin/env bash
# create-security-groups.sh: three-tier security groups that reference each other.
# Needs VPC_ID in the environment (source ../day-05-vpc-from-scratch/vpc-ids.env).
set -euo pipefail
: "${VPC_ID:?source day-05 vpc-ids.env first}"

mk() {  # name description
  aws ec2 create-security-group --vpc-id "$VPC_ID" --group-name "$1" --description "$2" \
    --tag-specifications "ResourceType=security-group,Tags=[{Key=Name,Value=$1},{Key=project,Value=aws-30-days}]" \
    --query GroupId --output text
}

SG_ALB=$(mk aws30-sg-alb "Public load balancer")
SG_APP=$(mk aws30-sg-app "Application servers")
SG_DB=$(mk aws30-sg-db "Database")

aws ec2 authorize-security-group-ingress --group-id "$SG_ALB" \
  --ip-permissions 'IpProtocol=tcp,FromPort=443,ToPort=443,IpRanges=[{CidrIp=0.0.0.0/0,Description="HTTPS from anywhere"}]' >/dev/null
aws ec2 authorize-security-group-ingress --group-id "$SG_APP" \
  --ip-permissions "IpProtocol=tcp,FromPort=8080,ToPort=8080,UserIdGroupPairs=[{GroupId=$SG_ALB,Description=\"From ALB only\"}]" >/dev/null
aws ec2 authorize-security-group-ingress --group-id "$SG_DB" \
  --ip-permissions "IpProtocol=tcp,FromPort=5432,ToPort=5432,UserIdGroupPairs=[{GroupId=$SG_APP,Description=\"From app only\"}]" >/dev/null

printf 'SG_ALB=%s\nSG_APP=%s\nSG_DB=%s\n' "$SG_ALB" "$SG_APP" "$SG_DB" | tee sg-ids.env
