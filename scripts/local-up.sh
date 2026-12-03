#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
for tool in docker kind kubectl helm; do require "$tool"; done
[[ "$KUBE_CONTEXT" == kind-portfolio && "$NAMESPACE" == portfolio && "$RELEASE" == portfolio-api ]] || { echo 'Local script requires dedicated default context, namespace and release.' >&2; exit 1; }
if ! kind get clusters | grep -Fxq portfolio; then
  kind create cluster --name portfolio --config kind/cluster.yaml --wait 180s
fi
IMAGE_TAG="${IMAGE_TAG:-local-$(date -u +%Y%m%d%H%M%S)}"
docker build --pull -t "portfolio-api:$IMAGE_TAG" application
kind load docker-image "portfolio-api:$IMAGE_TAG" --name portfolio
helm upgrade --install "$RELEASE" helm/portfolio-api --kube-context "$KUBE_CONTEXT" --namespace "$NAMESPACE" --create-namespace --reuse-values --set-string image.repository=portfolio-api --set-string image.tag="$IMAGE_TAG" --wait --atomic --timeout 5m
k get pods -o wide
