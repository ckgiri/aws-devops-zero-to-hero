#!/usr/bin/env bash
set -euo pipefail
systemctl enable aws30-app
systemctl restart aws30-app
