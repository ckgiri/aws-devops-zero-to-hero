#!/usr/bin/env bash
# Takes a manual snapshot and restores it to a new instance, aws30-db-restore.
# Restores always create a NEW instance; your app must point to its endpoint.
set -euo pipefail

SNAP="aws30-db-manual-$(date +%Y%m%d%H%M)"
aws rds create-db-snapshot --db-instance-identifier aws30-db --db-snapshot-identifier "$SNAP" >/dev/null
echo "Creating snapshot $SNAP (about 5 minutes)..."
aws rds wait db-snapshot-available --db-snapshot-identifier "$SNAP"

SG="$(aws rds describe-db-instances --db-instance-identifier aws30-db \
  --query 'DBInstances[0].VpcSecurityGroups[0].VpcSecurityGroupId' --output text)"
aws rds restore-db-instance-from-db-snapshot \
  --db-instance-identifier aws30-db-restore \
  --db-snapshot-identifier "$SNAP" \
  --db-instance-class db.t4g.micro \
  --db-subnet-group-name aws30-db \
  --vpc-security-group-ids "$SG" \
  --no-publicly-accessible >/dev/null
echo "Restoring to aws30-db-restore (about 10 minutes)..."
aws rds wait db-instance-available --db-instance-identifier aws30-db-restore
aws rds describe-db-instances --db-instance-identifier aws30-db-restore \
  --query 'DBInstances[0].Endpoint.Address' --output text
