#!/bin/bash
# Runs once at first boot (cloud-init). Installs Nginx and writes a page
# that shows which instance served it. Reads metadata with IMDSv2.
set -euxo pipefail

apt-get update -y
apt-get install -y nginx

TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
meta() {
  curl -s -H "X-aws-ec2-metadata-token: $TOKEN" "http://169.254.169.254/latest/meta-data/$1"
}

cat > /var/www/html/index.html <<HTML
<h1>Day 3: hello from $(meta instance-id)</h1>
<p>Availability zone: $(meta placement/availability-zone)</p>
HTML

systemctl enable --now nginx
