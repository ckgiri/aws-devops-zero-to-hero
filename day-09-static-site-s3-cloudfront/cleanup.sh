#!/usr/bin/env bash
# cleanup.sh: disable and delete the distribution, then the OAC and bucket.
set -euo pipefail
# shellcheck disable=SC1091
source site-ids.env

aws cloudfront get-distribution-config --id "$DIST_ID" --output json > /tmp/aws30-dist-full.json
ETAG=$(python3 -c 'import json; print(json.load(open("/tmp/aws30-dist-full.json"))["ETag"])')
python3 -c '
import json
d = json.load(open("/tmp/aws30-dist-full.json"))["DistributionConfig"]
d["Enabled"] = False
json.dump(d, open("/tmp/aws30-dist-disabled.json", "w"))
'
aws cloudfront update-distribution --id "$DIST_ID" --if-match "$ETAG" \
  --distribution-config file:///tmp/aws30-dist-disabled.json >/dev/null
echo "Disabling distribution (several minutes)..."
aws cloudfront wait distribution-deployed --id "$DIST_ID"

ETAG=$(aws cloudfront get-distribution --id "$DIST_ID" --query ETag --output text)
aws cloudfront delete-distribution --id "$DIST_ID" --if-match "$ETAG" && echo "Deleted $DIST_ID"

ETAG=$(aws cloudfront get-origin-access-control --id "$OAC_ID" --query ETag --output text)
aws cloudfront delete-origin-access-control --id "$OAC_ID" --if-match "$ETAG" && echo "Deleted OAC"

aws s3 rb "s3://$BUCKET" --force && rm -f site-ids.env
