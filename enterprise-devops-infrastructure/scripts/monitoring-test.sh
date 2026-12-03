#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
[[ "$KUBE_CONTEXT" == kind-portfolio && "$NAMESPACE" == portfolio && "$RELEASE" == portfolio-api ]] || { echo 'Monitoring test requires the dedicated local cluster.' >&2; exit 1; }
for tool in kubectl curl python3; do require "$tool"; done
mkdir -p evidence/raw
LOG=$(mktemp)
# Find the Prometheus service by the chart's release/component labels.
PROM_SVC=$(kubectl --context "$KUBE_CONTEXT" -n monitoring get svc -l 'release=monitoring,app=kube-prometheus-stack-prometheus' -o jsonpath='{.items[0].metadata.name}')
[[ -n "$PROM_SVC" ]]
kubectl --context "$KUBE_CONTEXT" -n monitoring port-forward "svc/$PROM_SVC" 19090:9090 --address 127.0.0.1 > "$LOG" 2>&1 &
PID=$!
trap 'kill "$PID" 2>/dev/null || true; rm -f "$LOG"' EXIT
for i in {1..90}; do
  if curl -fsS --max-time 3 -G --data-urlencode 'query=sum(portfolio_http_requests_total)' http://127.0.0.1:19090/api/v1/query > evidence/raw/prometheus-query.json 2>/dev/null && python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["status"]=="success" and any(float(r["value"][1])>0 for r in d["data"]["result"])' evidence/raw/prometheus-query.json; then
    curl -fsS --max-time 10 http://127.0.0.1:19090/api/v1/rules > evidence/raw/prometheus-rules.json
    python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); names={r["name"] for g in d["data"]["groups"] for r in g["rules"]}; assert {"PortfolioHighErrorRate","PortfolioDeploymentUnavailable"} <= names' evidence/raw/prometheus-rules.json
    echo 'PASS: Prometheus returned application metrics and both alert rule definitions.'
    exit 0
  fi
  sleep 2
done
cat "$LOG" >&2
printf 'No application metrics appeared before timeout. Inspect ServiceMonitor and Prometheus targets.\n' >&2
exit 1
