#!/usr/bin/env bash
# cleanup.sh: delete every object version and delete marker, then the bucket.
set -euo pipefail
BUCKET=${1:-}
if [ -z "$BUCKET" ] && [ -f bucket-ids.env ]; then
  # shellcheck disable=SC1091
  source bucket-ids.env
fi
: "${BUCKET:?usage: cleanup.sh <bucket> (or run where bucket-ids.env exists)}"

while true; do
  batch=$(aws s3api list-object-versions --bucket "$BUCKET" --max-items 1000 --output json | python3 -c '
import json, sys
data = json.load(sys.stdin)
objs = [{"Key": v["Key"], "VersionId": v["VersionId"]}
        for v in data.get("Versions", []) + data.get("DeleteMarkers", [])]
print(json.dumps({"Objects": objs, "Quiet": True}) if objs else "")
')
  [ -z "$batch" ] && break
  echo "$batch" > /tmp/aws30-delete.json
  aws s3api delete-objects --bucket "$BUCKET" --delete file:///tmp/aws30-delete.json >/dev/null
  echo "Deleted a batch of versions"
done

aws s3api delete-bucket --bucket "$BUCKET" && echo "Deleted bucket $BUCKET"
rm -f bucket-ids.env /tmp/aws30-delete.json
