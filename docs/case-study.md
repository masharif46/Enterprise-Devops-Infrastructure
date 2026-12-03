# Enterprise DevOps Infrastructure — Kubernetes reliability and observability

**Type:** Independent engineering portfolio lab.  
**Role:** Senior Linux & Infrastructure Engineer.  
**Reported local test date:** December 3, 2026.  
**Status:** Local Kubernetes deployment and controlled pod failure test reported successful; remaining validations pending.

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
| p95 successful-request latency | 5.19 ms |
| Longest observed failure window | 0 seconds |
| Delete request through rollout check | 4 seconds |
| Probe duration | 25.126 seconds |

The results are from the owner's supplied terminal transcript, summarized in [reported local evidence](../evidence/reported-local/README.md) and [transcribed failover result](../evidence/reported-local/failover-20261203T155628Z.json). The latency is from the sequential failover probe, not Prometheus histogram measurements. A finite successful test does not establish a production availability SLA or worker-node/AZ disaster recovery capability. These results precede v3, and are not a verified v3 GitHub run.

## Current validation and next steps

See [execution results](test-results.md) and [evidence workflow](evidence-workflow.md) for actual Prometheus/Grafana verification, GitHub CI, mocked Terraform tests, repeated Ansible execution, optional real AWS deployment and cleanup. Publish reviewed evidence links here as each test completes; do not replace pending statuses without results. No real client data or confidential military infrastructure information is included.

## Design trade-offs

Local kind minimizes cloud costs and allows repeatable failure experiments; its worker containers share one physical host. The stateless app avoids persistent data recovery concerns. The optional AWS topology uses two AZs but a single NAT gateway to limit lab expense, and does not claim AZ resilience. Alerts are local only; rule definitions being loaded is not proof of alert firing or notification delivery. The security gate requires the actual Trivy scan to pass and retains fixable HIGH/CRITICAL findings as blockers.

## Links

- [Public repository](https://github.com/masharif46/Enterprise-Devops-Infrastructure)
- [Live GitHub Actions](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions)
- [Architecture](architecture.svg)
- [Reported local evidence](../evidence/reported-local/README.md)
