#!/usr/bin/env bash
# Deletes the aws30-web repository and all its images.
set -euo pipefail
aws ecr delete-repository --repository-name aws30-web --force >/dev/null
echo "Repository aws30-web deleted."
