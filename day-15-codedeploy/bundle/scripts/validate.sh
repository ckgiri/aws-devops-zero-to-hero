#!/usr/bin/env bash
# Fails the deployment (and triggers rollback) if the app is not healthy within 60 seconds.
set -euo pipefail
for _ in $(seq 1 12); do
  if curl -fsS http://localhost/health | grep -q '"status":"ok"'; then
    echo "Healthy"
    exit 0
  fi
  sleep 5
done
echo "App did not become healthy" >&2
exit 1
