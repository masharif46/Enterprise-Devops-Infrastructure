#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
require helm; require kubectl
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts --force-update
helm repo update prometheus-community
# Select a compatible chart version explicitly if needed; record it in evidence.
VERSION_ARGS=()
if [[ -n "${MONITORING_CHART_VERSION:-}" ]]; then VERSION_ARGS=(--version "$MONITORING_CHART_VERSION"); fi
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack --kube-context "$KUBE_CONTEXT" --namespace monitoring --create-namespace -f monitoring/values.yaml "${VERSION_ARGS[@]}" --wait --timeout 10m
helm upgrade "$RELEASE" helm/portfolio-api --kube-context "$KUBE_CONTEXT" --namespace "$NAMESPACE" --reuse-values --set monitoring.enabled=true --wait --timeout 5m
kubectl --context "$KUBE_CONTEXT" -n monitoring create configmap portfolio-api-dashboard --from-file=portfolio-api.json=monitoring/dashboard.json --dry-run=client -o yaml | kubectl --context "$KUBE_CONTEXT" -n monitoring apply -f -
kubectl --context "$KUBE_CONTEXT" -n monitoring label configmap portfolio-api-dashboard grafana_dashboard=1 --overwrite
helm --kube-context "$KUBE_CONTEXT" -n monitoring list
