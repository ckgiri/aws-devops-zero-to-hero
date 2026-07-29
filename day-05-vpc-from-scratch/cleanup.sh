#!/usr/bin/env bash
# cleanup.sh: delete the Day 5 VPC in reverse dependency order, using vpc-ids.env.
set -u
[ -f vpc-ids.env ] || { echo "vpc-ids.env not found. Run from the day-05 folder."; exit 1; }
# shellcheck disable=SC1091
source vpc-ids.env

if [ -n "${NAT_ID:-}" ]; then
  aws ec2 delete-nat-gateway --nat-gateway-id "$NAT_ID" >/dev/null
  aws ec2 wait nat-gateway-deleted --nat-gateway-ids "$NAT_ID"
  echo "Deleted NAT $NAT_ID"
fi
[ -n "${EIP_ALLOC:-}" ] && aws ec2 release-address --allocation-id "$EIP_ALLOC" && echo "Released $EIP_ALLOC"
[ -n "${S3_EP:-}" ] && aws ec2 delete-vpc-endpoints --vpc-endpoint-ids "$S3_EP" >/dev/null && echo "Deleted $S3_EP"

for rt in "${PUB_RT:-}" "${PRI_RT:-}"; do
  [ -z "$rt" ] && continue
  for assoc in $(aws ec2 describe-route-tables --route-table-ids "$rt" \
                 --query "RouteTables[0].Associations[?!Main].RouteTableAssociationId" --output text); do
    aws ec2 disassociate-route-table --association-id "$assoc"
  done
  aws ec2 delete-route-table --route-table-id "$rt" && echo "Deleted $rt"
done

if [ -n "${IGW_ID:-}" ]; then
  aws ec2 detach-internet-gateway --internet-gateway-id "$IGW_ID" --vpc-id "$VPC_ID"
  aws ec2 delete-internet-gateway --internet-gateway-id "$IGW_ID" && echo "Deleted $IGW_ID"
fi

for s in "${PUB_A:-}" "${PUB_B:-}" "${PRI_A:-}" "${PRI_B:-}"; do
  [ -n "$s" ] && aws ec2 delete-subnet --subnet-id "$s" && echo "Deleted $s"
done

aws ec2 delete-vpc --vpc-id "$VPC_ID" && echo "Deleted $VPC_ID" && rm -f vpc-ids.env
