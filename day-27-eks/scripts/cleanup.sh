#!/usr/bin/env bash
# Delete the Service first so the load balancer is removed, then the cluster.
set -euo pipefail
cd "$(dirname "$0")/.."
kubectl delete namespace aws30 --ignore-not-found --wait=true
eksctl delete cluster -f cluster.yaml --wait
echo "EKS cluster deleted. Run day-25-docker-and-ecr/scripts/cleanup.sh to remove the image repository."
