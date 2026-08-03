#!/usr/bin/env bash
# cleanup.sh: remove Day 6 resources. Keeps the Day 5 VPC.
set -u
# shellcheck disable=SC1091
for f in flowlog-ids.env nacl-ids.env sg-ids.env ../day-05-vpc-from-scratch/vpc-ids.env; do
  [ -f "$f" ] && source "$f"
done

[ -n "${FLOW_LOG_ID:-}" ] && aws ec2 delete-flow-logs --flow-log-ids "$FLOW_LOG_ID" >/dev/null && echo "Deleted flow log"
aws logs delete-log-group --log-group-name /aws30/vpc-flow-logs 2>/dev/null && echo "Deleted log group"
aws iam delete-role-policy --role-name aws30-flow-logs --policy-name write-logs 2>/dev/null
aws iam delete-role --role-name aws30-flow-logs 2>/dev/null && echo "Deleted role"

if [ -n "${NACL_ID:-}" ]; then
  DEFAULT=$(aws ec2 describe-network-acls --filters Name=vpc-id,Values="$VPC_ID" Name=default,Values=true \
            --query "NetworkAcls[0].NetworkAclId" --output text)
  for assoc in $(aws ec2 describe-network-acls --network-acl-ids "$NACL_ID" \
                 --query "NetworkAcls[0].Associations[].NetworkAclAssociationId" --output text); do
    aws ec2 replace-network-acl-association --association-id "$assoc" --network-acl-id "$DEFAULT" >/dev/null
  done
  aws ec2 delete-network-acl --network-acl-id "$NACL_ID" && echo "Deleted NACL"
fi

for sg in "${SG_DB:-}" "${SG_APP:-}" "${SG_ALB:-}"; do
  [ -n "$sg" ] && aws ec2 delete-security-group --group-id "$sg" && echo "Deleted $sg"
done
rm -f flowlog-ids.env nacl-ids.env sg-ids.env
