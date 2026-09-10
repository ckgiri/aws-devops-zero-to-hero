#!/usr/bin/env bash
set -euo pipefail
dnf install -y -q python3 python3-pip
id aws30 >/dev/null 2>&1 || useradd --system --no-create-home aws30
mkdir -p /opt/aws30-app
