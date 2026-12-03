# Enterprise DevOps Infrastructure — Kubernetes reliability and observability

**Type:** Independent engineering portfolio lab.  
**Role:** Senior Linux & Infrastructure Engineer.  
**Reported local test date:** December 3, 2026.  
**Status:** Local Kubernetes failover, Prometheus/Grafana checks and Terraform mock tests passed in the reviewed December 3, 2026 artifacts. All five current CI jobs, including Ansible idempotence, security and Kubernetes rollback, passed on PR #12; optional AWS deployment remains pending.

## Objective

Demonstrate repeatable application deployment, service continuity during a controlled pod failure, and infrastructure observability. The repository includes optional AWS provisioning, configuration management, and CI automation. Those paths are not represented as completed until tested.

## Architecture and implementation

The owner ran the local Docker/kind environment, deployed a stateless FastAPI service using Helm, and verified that two ready replicas occupied different worker nodes. Health and readiness endpoints passed the automated smoke test. The owner deleted one active pod while a bounded, in-cluster HTTP probe sent sequential requests to the Kubernetes service, then waited for the deployment rollout to complete. The monitoring stack was installed with Helm; the dashboard ConfigMap was created and Grafana login was reported successful.

The source repository includes an AI-assisted starter implementation. The owner's recorded contribution is the deployment and testing documented above. Further engineering modifications, troubleshooting and design decisions should be documented in Git commits as they are performed; this case study does not claim sole authorship of all generated code or client production work.

## Measured local results

| Metric | Reported result |
| --- | --- |
| Total / successful HTTP requests | 123 / 123 |
| Failed requests | 0 |
| Request success rate | 100% |
| p95 successful-request latency | 4.94 ms |
| Longest observed failure window | 0 seconds |
| Delete request through rollout check | 4 seconds |
| Probe duration | 25.131 seconds |

The latest reviewed local result is [published here](../evidence/published/failover-results.json). The latency is from the sequential failover probe, not Prometheus histogram measurements. A finite successful test does not establish a production availability SLA or worker-node/AZ disaster recovery capability.

## Observability and infrastructure checks

The [Prometheus summary](../evidence/published/prometheus-summary.json) reports 2/2 targets up, two available replicas, a 0.0 observed HTTP 5xx ratio, 1.171 requests/second, and a histogram-estimated p95 of 0.00478 seconds. Twenty root requests were generated during the check. The two alert rules loaded, but alert firing and notification delivery were not tested. The [Grafana summary](../evidence/published/grafana-summary.json) confirms four queried panels and the [captured dashboard](../evidence/published/grafana-dashboard.png); its 5xx panel currently has a misleading 0–10,000% axis, so the numeric Prometheus summary is the reliable value for that measurement.

The [Terraform output](../evidence/published/terraform-summary.txt) records Terraform v1.17.3, successful configuration validation and two passing mocked-provider tests. This did not create or validate live AWS resources.

## Current validation and next steps

See [execution results](test-results.md) and [evidence workflow](evidence-workflow.md) for the current state of CI, repeated Ansible execution, optional real AWS deployment and cleanup. All five required jobs passed in [run 47169301456](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47169301456) on the portfolio branch; [PR #12](https://github.com/masharif46/Enterprise-Devops-Infrastructure/pull/12) is awaiting merge. The previous successful main run, [47150667605](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47150667605), used an older two-job workflow and is not used as current-workflow evidence. No real client data or confidential military infrastructure information is included.

## Design trade-offs

Local kind minimizes cloud costs and allows repeatable failure experiments; its worker containers share one physical host. The stateless app avoids persistent data recovery concerns. The optional AWS topology uses two AZs but a single NAT gateway to limit lab expense, and does not claim AZ resilience. Alerts are local only; rule definitions being loaded is not proof of alert firing or notification delivery. The security gate requires the actual Trivy scan to pass and retains fixable HIGH/CRITICAL findings as blockers.

## Links

- [Public repository](https://github.com/masharif46/Enterprise-Devops-Infrastructure)
- [Live GitHub Actions](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions)
- [Architecture](architecture.svg)
- [Reported local evidence](../evidence/reported-local/README.md)
