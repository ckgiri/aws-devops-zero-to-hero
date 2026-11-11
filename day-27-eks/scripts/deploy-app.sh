#!/usr/bin/env bash
# Applies the manifests with your ECR image and waits for the rollout.
# Usage: TAG=<image tag from Day 25> ./deploy-app.sh
set -euo pipefail
: "${TAG:?Set TAG to an image tag in aws30-web}"
cd "$(dirname "$0")/.."
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"

kubectl apply -f k8s/namespace.yaml
sed -e "s/ACCOUNT_ID/${ACCOUNT_ID}/" -e "s/:TAG/:${TAG}/" k8s/deployment.yaml | kubectl apply -f -
kubectl apply -f k8s/service.yaml -f k8s/hpa.yaml
kubectl -n aws30 rollout status deployment/web --timeout=5m
kubectl -n aws30 get pods,svc,hpa -o wide
