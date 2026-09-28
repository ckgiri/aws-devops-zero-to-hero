#!/usr/bin/env bash
# Run ON the instance (Session Manager). Installs Nginx and the CloudWatch agent,
# then starts the agent with ../agent/amazon-cloudwatch-agent.json.
# The instance role needs the CloudWatchAgentServerPolicy managed policy.
set -euo pipefail

CONFIG_URL="${CONFIG_URL:-https://raw.githubusercontent.com/ckgiri/aws-devops-zero-to-hero/main/day-18-cloudwatch/agent/amazon-cloudwatch-agent.json}"

sudo dnf install -y -q nginx amazon-cloudwatch-agent
sudo systemctl enable --now nginx
sudo curl -fsSL "$CONFIG_URL" -o /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config -m ec2 -s \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json
sudo /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a status
