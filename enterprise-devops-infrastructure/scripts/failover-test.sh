#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
require kubectl
[[ "$KUBE_CONTEXT" == kind-portfolio && "$NAMESPACE" == portfolio && "$RELEASE" == portfolio-api ]] || { echo 'Failure test is restricted to the dedicated local lab.' >&2; exit 1; }
SELECTOR="app.kubernetes.io/instance=$RELEASE,app.kubernetes.io/name=portfolio-api"
k rollout status "deployment/$RELEASE" --timeout=120s
AVAILABLE="$(k get deployment "$RELEASE" -o jsonpath='{.status.availableReplicas}')"
[[ "$AVAILABLE" =~ ^[0-9]+$ && "$AVAILABLE" -ge 2 ]] || { echo 'Two available replicas required.' >&2; exit 1; }
IMAGE="$(k get deployment "$RELEASE" -o jsonpath='{.spec.template.spec.containers[0].image}')"
VICTIM="$(k get pods -l "$SELECTOR" -o jsonpath='{.items[0].metadata.name}')"
CLIENT="portfolio-probe-$(date +%s)-$$"
trap 'k delete pod "$CLIENT" --ignore-not-found --wait=false >/dev/null 2>&1 || true' EXIT
k run "$CLIENT" --image="$IMAGE" --image-pull-policy=IfNotPresent --restart=Never --overrides='{"spec":{"automountServiceAccountToken":false}}' --command -- sleep 180
k wait --for=condition=Ready "pod/$CLIENT" --timeout=120s
mkdir -p evidence/raw
FILE="evidence/raw/failover-$(date -u +%Y%m%dT%H%M%SZ).json"
k exec -i "$CLIENT" -- python - --url "http://$RELEASE:8080/health" --seconds 25 < scripts/probe.py > "$FILE" &
PROBE_PID=$!
sleep 4
START=$(date +%s)
k delete pod "$VICTIM" --wait=false
k wait --for=delete "pod/$VICTIM" --timeout=120s
k rollout status "deployment/$RELEASE" --timeout=120s
RECOVERY_SECONDS=$(($(date +%s)-START))
wait "$PROBE_PID"
cat "$FILE"
echo "Time from delete request through rollout check: $RECOVERY_SECONDS seconds."
echo "Raw result: $FILE. Review before publishing."
