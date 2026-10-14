#!/usr/bin/env bash
# Deletes the restored instance and manual snapshots, then destroys the Terraform stack.
set -euo pipefail
cd "$(dirname "$0")/.."

aws rds delete-db-instance --db-instance-identifier aws30-db-restore --skip-final-snapshot 2>/dev/null &&
  aws rds wait db-instance-deleted --db-instance-identifier aws30-db-restore || true

for s in $(aws rds describe-db-snapshots --snapshot-type manual \
  --query "DBSnapshots[?starts_with(DBSnapshotIdentifier, 'aws30-db-manual-')].DBSnapshotIdentifier" --output text); do
  aws rds delete-db-snapshot --db-snapshot-identifier "$s" >/dev/null
done

(cd terraform && terraform destroy -auto-approve)
echo "Day 21 cleanup done."
