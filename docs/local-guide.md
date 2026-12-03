# Local operations runbook

Use the dedicated kind context `kind-portfolio`; these examples must not be pointed at a real client or production cluster.

## Inspect and generate traffic

```bash
kubectl --context kind-portfolio -n portfolio get deployment,pods,svc,pdb -o wide
kubectl --context kind-portfolio -n portfolio port-forward svc/portfolio-api 8080:8080
# New terminal:
curl -fsS http://localhost:8080/
python scripts/probe.py --url http://127.0.0.1:8080/health --seconds 30 --interval 0.1
```

The probe is sequential and bounded (not a concurrent benchmark). It measures response latency, success rate, and observed failure windows. Port-forward is suitable for smoke tests, not service-level failover proof. Use `make failover` for the in-cluster service probe. Save real output in `evidence/raw/`, review it, and publish only sanitized excerpts.

## Reliability test

```bash
make failover
kubectl --context kind-portfolio -n portfolio get pods -o wide
```

Record starting replicas, deleted pod, elapsed recovery check and observed errors. A PDB protects certain voluntary evictions, not direct pod deletions or every node failure. Soft topology spread encourages separation but does not guarantee separate nodes or zones. This test demonstrates one pod disruption; it does not establish production availability or an SLA.

## Rollback

```bash
make local-up  # creates a new tagged build and Helm revision
helm --kube-context kind-portfolio -n portfolio history portfolio-api
# Choose an existing, known-good revision from the history (example: 1):
helm --kube-context kind-portfolio -n portfolio rollback portfolio-api 1 --wait --timeout 5m
make smoke
```

If a revision does not exist, do not invent one. Confirm its image still exists on kind nodes. Record observed time and results; data recovery is not applicable to this stateless app.

## Monitoring

```bash
make monitoring
kubectl --context kind-portfolio -n portfolio get servicemonitor,prometheusrule
kubectl --context kind-portfolio -n monitoring get svc
kubectl --context kind-portfolio -n monitoring port-forward svc/monitoring-grafana 3000:80
```

Open Grafana locally and find `Portfolio API - Service Overview`. Generate traffic first. In Prometheus, confirm targets and query `portfolio_http_requests_total`. A datasource UID of `prometheus` is assumed; if the dashboard cannot find its datasource, edit the datasource mapping or set the actual UID in `monitoring/dashboard.json` and rerun the monitoring installer. Alertmanager has no external delivery receiver configured; inspect firing alerts locally. The monitoring installation defaults to the repository's current chart; set `MONITORING_CHART_VERSION` to a compatible version for repeatable deployments and record it.

## Teardown

```bash
make local-down
```

This deletes the named kind cluster and local monitoring state. It does not remove Docker images or any AWS resources. Stop any port-forward processes and remove only lab images if you need disk space.
