#!/bin/bash
# Installs Nginx and a page that shows which instance and zone served the request.
dnf install -y nginx
TOKEN=$(curl -s -X PUT http://169.254.169.254/latest/api/token -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)
cat > /usr/share/nginx/html/index.html <<HTML
<h1>AWS Zero to Hero, Day 20</h1>
<p>Served by <b>$ID</b> in <b>$AZ</b></p>
HTML
echo ok > /usr/share/nginx/html/health
systemctl enable --now nginx
