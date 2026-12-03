#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
for tool in docker kind kubectl helm python3; do require "$tool"; done
[[ "$KUBE_CONTEXT" == kind-portfolio && "$NAMESPACE" == portfolio && "$RELEASE" == portfolio-api ]] || { echo 'Rollback is restricted to the dedicated kind lab.' >&2; exit 1; }
h() { helm --kube-context "$KUBE_CONTEXT" -n "$NAMESPACE" "$@"; }
OLD_IMAGE="$(k get deployment "$RELEASE" -o jsonpath='{.spec.template.spec.containers[0].image}')"
[[ "$OLD_IMAGE" == portfolio-api:* ]] || { echo 'Expected locally built portfolio-api image.' >&2; exit 1; }
REVISION="$(h history "$RELEASE" -o json | python3 -c 'import json,sys; print([r for r in json.load(sys.stdin) if r["status"] == "deployed"][-1]["revision"])')"
TAG="rollback-candidate-$(date +%s)-$$"
docker tag "$OLD_IMAGE" "portfolio-api:$TAG"
kind load docker-image "portfolio-api:$TAG" --name portfolio
h upgrade "$RELEASE" helm/portfolio-api --reuse-values --set-string image.tag="$TAG" --wait --atomic --timeout 5m
[[ "$(k get deployment "$RELEASE" -o jsonpath='{.spec.template.spec.containers[0].image}')" == "portfolio-api:$TAG" ]]
bash scripts/smoke-test.sh
START="$(date +%s)"
h rollback "$RELEASE" "$REVISION" --wait --timeout 5m
[[ "$(k get deployment "$RELEASE" -o jsonpath='{.spec.template.spec.containers[0].image}')" == "$OLD_IMAGE" ]]
bash scripts/smoke-test.sh
printf 'Rollback to revision %s restored %s in %s seconds (including smoke test).\n' "$REVISION" "$OLD_IMAGE" "$(($(date +%s)-START))"
h history "$RELEASE"
