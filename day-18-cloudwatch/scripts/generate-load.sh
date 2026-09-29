#!/usr/bin/env bash
# Run ON the instance. Sends normal and failing requests, then burns CPU for 12 minutes.
set -euo pipefail

for _ in $(seq 1 50); do curl -s -o /dev/null localhost/; done
for _ in $(seq 1 10); do curl -s -o /dev/null localhost/does-not-exist; done

# Force 502 responses: a server on port 8081 proxies to a closed port. It logs to the same access.log.
echo 'server { listen 8081; location / { proxy_pass http://127.0.0.1:9; } }' |
  sudo tee /etc/nginx/conf.d/aws30-broken.conf >/dev/null
sudo nginx -t && sudo systemctl reload nginx
for _ in $(seq 1 20); do curl -s -o /dev/null localhost:8081/; done

echo "Burning CPU for 12 minutes (Ctrl+C to stop)..."
timeout 720 sha256sum /dev/zero || true
