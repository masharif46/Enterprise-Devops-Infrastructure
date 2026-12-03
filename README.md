# Enterprise DevOps Infrastructure

**Independent engineering portfolio lab** | Linux · Infrastructure as Code · Kubernetes · CI/CD · Observability

This project demonstrates how to build, deploy, observe, and recover a small Python API using repeatable infrastructure workflows. A local Kubernetes environment provides a practical way to explore deployment and failure recovery; an optional AWS configuration extends the design to a cloud sandbox.

[![Portfolio CI](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/workflows/ci.yml)

This is an engineering lab, not a production-certified platform or a claim of client work. Results below are scoped to the environments and dates recorded in their evidence.

## Evidence at a glance

| Area | Verified result | Evidence |
| --- | --- | --- |
| Kubernetes recovery | Controlled local pod deletion: 123/123 requests succeeded, p95 4.94 ms, no observed failure window; rollout check completed in 4 seconds | [Failover results](evidence/published/failover-results.json) |
| Observability | Two targets and replicas available; observed HTTP 5xx ratio 0%; histogram p95 approximately 4.78 ms | [Prometheus summary](evidence/published/prometheus-summary.json) · [Grafana verification](evidence/published/grafana-summary.json) |
| Terraform | Configuration validated; two mocked tests passed | [Mock test output](evidence/published/terraform-summary.txt) |
| CI | Five jobs passed on `main`, including Ansible idempotence, container security, and Kubernetes failover and rollback | [GitHub Actions run](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47170793527) |

The local results were captured on December 3, 2026. They are bounded lab measurements, not an SLA or an availability guarantee. Alert delivery was not tested; Terraform mock tests did not create AWS resources. See the [case study](docs/case-study.md), [execution results](docs/test-results.md), and [validation status](docs/validation-status.md) for scope and limitations.

## Architecture

![Architecture: local Kubernetes path and optional AWS path](docs/architecture.svg)

- **Local:** Docker image → three-node kind cluster → Helm → ClusterIP service → two API replicas.
- **Observability:** Prometheus Operator, Grafana and Alertmanager via kube-prometheus-stack, with a ServiceMonitor, alert rules and dashboard.
- **Optional AWS:** Terraform provisions a two-AZ VPC, EKS worker subnets, a managed node group, ECR and IAM. An optional EC2 host supports the Ansible lab.
- **Delivery:** GitHub Actions validates the local stack. Optional cloud workflows use OIDC and require a separately configured sandbox and authorized runner.

## Quick start

Run from the repository root on Linux, macOS or WSL. You need Bash, Python 3.12+, Docker with 8 GB RAM available (12 GB recommended for monitoring), kind, kubectl, Helm 3 and curl.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r application/requirements-dev.txt
make test
make local-up
make smoke
```

The lab creates a Docker-based cluster named `portfolio`. For a controlled pod deletion and Helm rollback in that dedicated cluster, run `make failover` and `make rollback`. Use `make local-down` to delete it. See the [local operations guide](docs/local-guide.md) for monitoring, load testing and teardown; do not run failure tests on production systems.

## Security and operational scope

The Helm chart includes workload security defaults, health probes and a disruption budget. CI scans the container and blocks fixable HIGH and CRITICAL vulnerabilities; the full report also includes findings without fixes. Terraform tests cover a rejected open API CIDR. Ansible is executed twice on a disposable CI runner to check idempotence.

Before production use, independently review access controls, network exposure, secrets management, image and dependency policies, backups, recovery objectives, monitoring and alert delivery. The pod deletion probe does not test node or availability-zone disaster recovery. A real AWS deployment and cleanup remain to be validated in an authorized sandbox. See the [validation status](docs/validation-status.md) and [AWS guide](docs/aws-guide.md).

## Grafana dashboard

![Grafana dashboard showing request rate, 5xx ratio, latency and available replicas](evidence/published/grafana-dashboard-corrected.png)

The refreshed local capture shows the 5xx panel on a 0–100% scale. The earlier [published capture](evidence/published/grafana-dashboard.png) remains alongside its original summary for traceability.

## Screenshots of verification

The Prometheus view is filtered to the two application targets, both up at capture time. Separate kind control-plane scrape targets reported connection failures; this image does not represent the health of every monitoring target.

![Prometheus application targets, both up](evidence/published/prometheus-api-targets.png)

The GitHub Actions capture shows the five successful jobs for the [merged main-branch run](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47170793527).

![GitHub Actions run with five successful jobs](evidence/published/github-actions-ci.png)

## CI and optional cloud deployment

Portfolio CI runs Python checks, Terraform validation and mock tests, Ansible execution and idempotence, container scanning, and a kind/Helm deployment with failover and rollback. Artifacts are available from each workflow run. See [CI troubleshooting](docs/ci-troubleshooting.md).

AWS deployment is optional and billable. Read the [AWS deployment guide](docs/aws-guide.md) and [workflow guide](docs/aws-workflows.md), use an isolated account, review costs, and clean up resources after use. AWS resources are not provisioned automatically on push. The public repository cannot deploy to AWS without the separately configured private sandbox workflow.

## Documentation and evidence

- [Engineering case study](docs/case-study.md) · [Architecture diagram](docs/architecture.svg)
- [Execution results](docs/test-results.md) · [Validation status](docs/validation-status.md) · [Evidence checklist](docs/evidence-checklist.md)
- [Published evidence](evidence/published/) · [Evidence collection workflow](docs/evidence-workflow.md)
- [Local operations](docs/local-guide.md) · [Ansible lab](ansible/README.md) · [AWS guide](docs/aws-guide.md)

The repository contains the API in `application/`, AWS configuration in `terraform/`, Ansible roles in `ansible/`, the Helm chart in `helm/portfolio-api/`, and monitoring configuration in `monitoring/`. Raw evidence is ignored by Git; review and sanitize artifacts before publishing them.

## License

MIT. See [LICENSE](LICENSE). Review the code and dependencies before use.
