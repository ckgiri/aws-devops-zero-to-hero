#!/usr/bin/env bash
set -euo pipefail
cd /opt/aws30-app
python3 -m venv .venv
.venv/bin/pip install --quiet -r requirements.txt
chown -R aws30:aws30 /opt/aws30-app
systemctl daemon-reload
