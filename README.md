# Enterprise DevOps Infrastructure

**Independent engineering portfolio lab** | Linux • IaC • AWS • Kubernetes • CI/CD • Observability

A reproducible reference environment for a small Python API. This project is designed for hands-on demonstration, not a claim of completed client work or a production-certified platform. See [validation status](docs/validation-status.md) and review the dated owner-reported local results and record your own new validation before using it as evidence in an application.

## Live CI status

[![Portfolio CI](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/workflows/ci.yml)

The badge reflects actual GitHub results, not a packaging claim. See [update instructions](docs/UPDATE.md) to replace the original starter safely in the existing repository and run CI.

## Reviewed local results — December 3, 2026

| Controlled pod deletion test | Reviewed result |
| --- | --- |
| Successful requests | 123/123 (100%) |
| p95 successful request latency | 4.94 ms |
| Observed failure window | 0 seconds |
| Deletion through rollout check | 4 seconds |

Source: [published failover result](evidence/published/failover-results.json), captured by the local controlled pod deletion probe. This is not a production availability or worker-node/AZ disaster-recovery claim. See [case study](docs/case-study.md) and [execution results](docs/test-results.md).

## Architecture

![Architecture: local Kubernetes path and optional AWS path](docs/architecture.svg)

- Local: Docker image → three-node kind cluster → Helm → ClusterIP service → two application replicas. The CI workflow tests this path on a GitHub-hosted runner.
- Optional AWS: Terraform/OpenTofu provisions a two-AZ VPC, private EKS worker subnets, managed node group, ECR and IAM. A separate optional EC2 Linux host is available for Ansible.
- Monitoring: Prometheus Operator, Grafana and Alertmanager via kube-prometheus-stack; app ServiceMonitor, alert rule and dashboard included.
- Optional AWS CD: manually dispatched GitHub Actions deployment via OIDC and a trusted runner with authorized EKS connectivity. No static cloud keys in the repository.

## Quick start (no AWS required)

Prerequisites: Bash (Linux/macOS/WSL), Python 3.12+, Docker with 8 GB RAM available (12 GB recommended for monitoring), kind, kubectl, Helm 3 and curl. Install tools from official vendor instructions. Run these commands from the repository root.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r application/requirements-dev.txt
make test
make local-up
make smoke
make failover
make rollback
```

`make local-up` creates only a local Docker-based Kubernetes cluster named `portfolio`. All scripts explicitly target `kind-portfolio` unless configured otherwise. `make smoke` starts a temporary port-forward and checks the API. `make failover` deletes one app pod in this dedicated lab, probes the service from inside the cluster, then waits for deployment recovery. It is not a full AZ or disaster-recovery test.

```bash
# Optional monitoring (may take several minutes and needs more RAM)
make monitoring
make metrics
# Optional automated screenshot (install browser first):
python -m pip install -r scripts/requirements-observability.txt
python -m playwright install chromium
make grafana-screenshot
kubectl --context kind-portfolio -n monitoring get pods
kubectl --context kind-portfolio -n monitoring port-forward svc/monitoring-grafana 3000:80
# In another terminal, get the generated password (never publish it):
kubectl --context kind-portfolio -n monitoring get secret monitoring-grafana -o jsonpath='{.data.admin-password}' | base64 -d; echo
# Browse http://localhost:3000; sign in as admin.
```

See [local operations](docs/local-guide.md) for load testing, dashboards, rollbacks and teardown. `make local-down` deletes the dedicated cluster. Do not run failure tests on production systems.

## AWS deployment (optional; billable)

Read [AWS deployment guide](docs/aws-guide.md) and [AWS workflow guide](docs/aws-workflows.md) first. Nothing provisions AWS automatically on push. EKS, EC2, EBS, NAT and data transfer can incur charges; configure budgets/alerts before provisioning. Use an isolated sandbox account and destroy all resources when finished. The app is private by default (ClusterIP); AWS ALB/Ingress, RDS and S3 application integration are intentionally not included in this stateless lab.

## Ansible

See [Ansible lab](ansible/README.md) for inventory, supported Linux families, package baseline, optional SSH settings, and repeated-run evidence. Use only a disposable VM you own or administer with authorization.

## CI/CD and execution evidence

| Workflow / job | What it executes | AWS cost |
| --- | --- | --- |
| Portfolio CI: Python | API tests, security policy tests, static validation, dependency check | None |
| Portfolio CI: Terraform | Provider init, validate, mocked AWS apply/assertions and rejected open API CIDR | None |
| Portfolio CI: Ansible | Actual Linux role execution twice on a fresh GitHub-hosted runner; second run must have zero changes | None |
| Portfolio CI: security | Patched image build, Trivy JSON scan, blocking policy on fixable HIGH/CRITICAL findings | None |
| Portfolio CI: Kubernetes | Helm lint/render, real local kind deployment, smoke, pod replacement and Helm rollback | None |
| Local observability and dashboard evidence | Automatic on main / manual dispatch: live Prometheus query checks, Grafana data-source checks and browser screenshot | None |
| Optional AWS infrastructure | Private sandbox only: manual Terraform plan/apply/destroy with OIDC and protected S3 state | Billable if applied |
| Deploy to optional AWS lab | Private deployment mirror: manual ECR push, EKS Helm deployment and smoke test | Billable |

The five CI jobs are independent, so the local integration evidence remains available if the security scan fails. Overall CI is still red if any required job fails. Download the named artifacts from each workflow run. The security job records all vulnerability severities and keeps the original blocking policy for fixable HIGH/CRITICAL findings; a failed scanner or missing/invalid report also fails the job. No CVE suppression is included. See [troubleshooting](docs/ci-troubleshooting.md).

Use only the manual cloud workflows after configuring a dedicated sandbox and protected GitHub environments. The public repository deliberately cannot deploy to AWS. For a simpler cloud path, use the local, account-checked `make aws-plan`, `make aws-apply`, `make aws-deploy`, `make aws-destroy-plan` and `make aws-destroy` commands (see guide). GitLab CI remains an optional API test pipeline for a mirror.

## Repository map

| Path | Contents |
| --- | --- |
| `application/` | FastAPI service, tests, Dockerfile, Python dependencies |
| `terraform/` | AWS VPC, EKS, ECR, IAM, optional Linux VM and CI role |
| `ansible/` | Inventory example, common and optional SSH baseline roles |
| `helm/portfolio-api/` | Secure workload defaults, probes, PDB, metrics integration |
| `monitoring/` | Helm values, Grafana dashboard |
| `scripts/` | Local deploy, health check, failover, load test, cleanup |
| `docs/` | Architecture, security, runbooks, case-study and evidence templates |

## Portfolio evidence — v3

Follow the [complete evidence workflow](docs/evidence-workflow.md). The [case study](docs/case-study.md) and [reported local evidence](evidence/reported-local/README.md) include the owner's actual reported local results, with source and scope limitations. [Results](docs/test-results.md) and [checklist](docs/evidence-checklist.md) identify remaining validation.

| Command | Evidence generated |
| --- | --- |
| `make metrics` | Prometheus live queries, target health, alert rules and observed request traffic |
| `make grafana-screenshot` | Live dashboard screenshot and verified data-source queries |
| `make ci-evidence CI_RUN_ID=<actual-run-id>` | Actual GitHub run metadata, job conclusions and available artifacts |
| `make terraform-check` | Isolated Terraform validate and mocked-provider test output |
| `make ansible-vm-check` | Actual two-run recaps on reviewed authorized disposable VM inventory (requires confirmation) |
| `make aws-evidence` | Real read-only verification of a deployed authorized AWS sandbox (after manual provisioning/deployment) |

Raw outputs are ignored by Git. Review and copy selected sanitized files into `evidence/published/`, and commit actual results and links. No fabricated CI runs, Grafana images, or AWS deployment results are included. Do not publish customer data, credentials, cloud identifiers, sensitive military material or unapproved client information.

### Engineering Case Study & Project Evidence

This independent engineering portfolio demonstrates Linux infrastructure automation, Kubernetes reliability, Infrastructure as Code, CI/CD and observability. The local measurements below come from the dated artifacts linked here; they are bounded lab results, not an SLA.

| Component | Evidence |
| --- | --- |
| Kubernetes reliability | [Controlled failover results](evidence/published/failover-results.json) — 123/123 requests succeeded; p95 4.94 ms; observed failure window 0 s. |
| Prometheus | [Application metrics](evidence/published/prometheus-summary.json) — 2/2 targets up, 2 replicas available, 0% observed HTTP 5xx ratio, histogram p95 about 4.78 ms. Alert delivery was not tested. |
| Grafana | [Dashboard verification](evidence/published/grafana-summary.json) and [dashboard screenshot](evidence/published/grafana-dashboard.png). The 5xx panel axis needs visual correction; use its numeric summary for the measured ratio. |
| Terraform | [Mock test output](evidence/published/terraform-summary.txt) — configuration valid; 2 mock tests passed; no AWS resources were created. |
| GitHub Actions | [Portfolio CI runs](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions). The latest successful main run collected during this review is documented in [execution results](docs/test-results.md); its older two-job workflow does not cover all current required jobs. |

Project documentation: [engineering case study](docs/case-study.md), [architecture](docs/architecture.svg), [execution results](docs/test-results.md), and [published evidence directory](evidence/published/).

#### Grafana Observability Dashboard

![Grafana dashboard](evidence/published/grafana-dashboard.png)

The 5xx panel axis currently spans 0–10,000%; use the Prometheus summary for the measured ratio until the dashboard scaling is corrected.

- [Engineering case study](docs/case-study.md)
- [Architecture diagram](docs/architecture.svg)
- [Execution results](docs/test-results.md)
- [Evidence checklist](docs/evidence-checklist.md)
- [Published evidence](evidence/published/)

## License

MIT. See [LICENSE](LICENSE). Review all code and verify dependencies before use. This lab is provided as-is.
