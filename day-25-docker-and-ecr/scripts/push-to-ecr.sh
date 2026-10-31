#!/usr/bin/env bash
# Creates the aws30-web ECR repository (scan on push, immutable tags, lifecycle policy),
# then builds and pushes the image tagged with the Git commit.
# Usage: ./push-to-ecr.sh [tag]
set -euo pipefail
cd "$(dirname "$0")/.."

REGION="${AWS_REGION:-us-east-1}"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
REPO="aws30-web"
REGISTRY="${ACCOUNT_ID}.dkr.ecr.${REGION}.amazonaws.com"
TAG="${1:-$(git rev-parse --short HEAD)}"

if ! aws ecr describe-repositories --repository-names "$REPO" >/dev/null 2>&1; then
  aws ecr create-repository --repository-name "$REPO" \
    --image-tag-mutability IMMUTABLE \
    --image-scanning-configuration scanOnPush=true \
    --encryption-configuration encryptionType=AES256 >/dev/null
  aws ecr put-lifecycle-policy --repository-name "$REPO" \
    --lifecycle-policy-text file://policies/lifecycle-policy.json >/dev/null
fi

aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"

docker build --platform linux/amd64 \
  --build-arg BUILDKIT_INLINE_CACHE=1 \
  --build-arg "APP_VERSION=${TAG}" \
  -t "${REGISTRY}/${REPO}:${TAG}" app
docker push "${REGISTRY}/${REPO}:${TAG}"

echo "Waiting for the vulnerability scan..."
aws ecr wait image-scan-complete --repository-name "$REPO" --image-id "imageTag=${TAG}"
aws ecr describe-image-scan-findings --repository-name "$REPO" --image-id "imageTag=${TAG}" \
  --query 'imageScanFindings.findingSeverityCounts'
echo "Image: ${REGISTRY}/${REPO}:${TAG}"
