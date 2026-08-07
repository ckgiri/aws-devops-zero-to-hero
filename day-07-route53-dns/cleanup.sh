#!/usr/bin/env bash
# cleanup.sh: empty and delete the Day 7 private hosted zone.
set -euo pipefail
[ -f zone-ids.env ] || { echo "zone-ids.env not found"; exit 1; }
# shellcheck disable=SC1091
source zone-ids.env

# Build one DELETE batch for every record except SOA and NS at the apex
aws route53 list-resource-record-sets --hosted-zone-id "$ZONE_ID" --output json | python3 -c '
import json, sys
sets = json.load(sys.stdin)["ResourceRecordSets"]
changes = [{"Action": "DELETE", "ResourceRecordSet": s} for s in sets if s["Type"] not in ("SOA", "NS")]
print(json.dumps({"Changes": changes}))
' > /tmp/aws30-delete-batch.json

if grep -q '"Action"' /tmp/aws30-delete-batch.json; then
  aws route53 change-resource-record-sets --hosted-zone-id "$ZONE_ID" \
    --change-batch file:///tmp/aws30-delete-batch.json >/dev/null
  echo "Deleted records"
fi
aws route53 delete-hosted-zone --id "$ZONE_ID" >/dev/null && echo "Deleted zone $ZONE_ID"
rm -f zone-ids.env /tmp/aws30-delete-batch.json
