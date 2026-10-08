#!/usr/bin/env bash
# Calls the ALB every second and prints which instance answered.
# Usage: ./watch.sh http://aws30-alb-123.us-east-1.elb.amazonaws.com
set -euo pipefail
URL="${1:?Pass the ALB URL}"
while true; do
  printf '%s  ' "$(date +%T)"
  curl -s --max-time 2 "$URL" | grep -o 'i-[0-9a-f]*.*<b>[a-z0-9-]*' | sed 's/<\/b> in <b>/ /' || echo "no answer"
  sleep 1
done
