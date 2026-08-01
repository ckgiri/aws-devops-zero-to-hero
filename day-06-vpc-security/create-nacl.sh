#!/usr/bin/env bash
# create-nacl.sh: custom NACL for the public subnets that blocks one range.
# Needs VPC_ID, PUB_A, PUB_B (source ../day-05-vpc-from-scratch/vpc-ids.env).
set -euo pipefail
: "${VPC_ID:?}" "${PUB_A:?}" "${PUB_B:?}"
BLOCK=${BLOCK_CIDR:-203.0.113.0/24}

NACL=$(aws ec2 create-network-acl --vpc-id "$VPC_ID" \
  --tag-specifications 'ResourceType=network-acl,Tags=[{Key=Name,Value=aws30-public-nacl},{Key=project,Value=aws-30-days}]' \
  --query NetworkAcl.NetworkAclId --output text)

entry() { aws ec2 create-network-acl-entry --network-acl-id "$NACL" "$@"; }
entry --ingress --rule-number 50  --protocol -1 --rule-action deny  --cidr-block "$BLOCK"
entry --ingress --rule-number 100 --protocol tcp --port-range From=443,To=443     --rule-action allow --cidr-block 0.0.0.0/0
entry --ingress --rule-number 110 --protocol tcp --port-range From=1024,To=65535  --rule-action allow --cidr-block 0.0.0.0/0
entry --egress  --rule-number 100 --protocol -1 --rule-action allow --cidr-block 0.0.0.0/0

# Move both public subnets from the default NACL to the new one
for subnet in "$PUB_A" "$PUB_B"; do
  assoc=$(aws ec2 describe-network-acls --filters Name=association.subnet-id,Values="$subnet" \
    --query "NetworkAcls[0].Associations[?SubnetId=='$subnet'].NetworkAclAssociationId" --output text)
  aws ec2 replace-network-acl-association --association-id "$assoc" --network-acl-id "$NACL" >/dev/null
done
echo "NACL_ID=$NACL" | tee nacl-ids.env
