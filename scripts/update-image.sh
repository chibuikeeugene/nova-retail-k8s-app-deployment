#!/usr/bin/env bash

set -euo pipefail

ENVIRONMENT="$1"
IMAGE="$2"
TAG="$3"

case "$ENVIRONMENT" in
  dev|staging|prod) ;;
  *) echo "Invalid environment"; exit 1 ;;
esac

cd "k8s-order-api/kubernetes/overlays/$ENVIRONMENT"

kustomize edit set image \
  "order-api=${IMAGE}:${TAG}"