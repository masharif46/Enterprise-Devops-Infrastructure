# Enterprise DevOps Infrastructure

**Independent engineering portfolio lab** | Linux • IaC • AWS • Kubernetes • CI/CD • Observability

A reproducible reference environment for a small Python API. This project is designed for hands-on demonstration, not a claim of completed client work or a production-certified platform. See [validation status](docs/validation-status.md) and record your own results before using it as evidence in an application.

## Publish on GitHub

Create an empty repository named `enterprise-devops-infrastructure` (no initial README/license). In the extracted project directory, run `git init -b main`, `git add .`, `git commit -m "Initial portfolio lab"`, `git remote add origin https://github.com/YOUR_USERNAME/enterprise-devops-infrastructure.git`, and `git push -u origin main`. Using Git rather than dragging files ensures hidden `.github` workflows and `.gitignore` are included. Verify the Actions tab; run **Portfolio CI** if it did not start automatically.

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
```

`make local-up` creates only a local Docker-based Kubernetes cluster named `portfolio`. All scripts explicitly target `kind-portfolio` unless configured otherwise. `make smoke` starts a temporary port-forward and checks the API. `make failover` deletes one app pod in this dedicated lab, probes the service from inside the cluster, then waits for deployment recovery. It is not a full AZ or disaster-recovery test.

```bash
# Optional monitoring (may take several minutes and needs more RAM)
make monitoring
kubectl --context kind-portfolio -n monitoring get pods
kubectl --context kind-portfolio -n monitoring port-forward svc/monitoring-grafana 3000:80
# In another terminal, get the generated password (never publish it):
kubectl --context kind-portfolio -n monitoring get secret monitoring-grafana -o jsonpath='{.data.admin-password}' | base64 -d; echo
# Browse http://localhost:3000; sign in as admin.
```

See [local operations](docs/local-guide.md) for load testing, dashboards, rollbacks and teardown. `make local-down` deletes the dedicated cluster. Do not run failure tests on production systems.

## AWS deployment (optional; billable)

Read [AWS deployment guide](docs/aws-guide.md) first. Nothing provisions AWS automatically on push. EKS, EC2, EBS, NAT and data transfer can incur charges; configure budgets/alerts before provisioning. Use an isolated sandbox account and destroy all resources when finished. The app is private by default (ClusterIP); AWS ALB/Ingress, RDS and S3 application integration are intentionally not included in this stateless lab.

## Ansible

See [Ansible lab](ansible/README.md) for inventory, supported Linux families, package baseline, optional SSH settings, and repeated-run evidence. Use only a disposable VM you own or administer with authorization.

## CI/CD

- `.github/workflows/ci.yml`: API tests, shell/YAML checks, Terraform fmt/validate, Ansible syntax, Docker image scanning, Helm lint and kind integration.
- `.github/workflows/deploy-aws.yml`: opt-in AWS deployment via GitHub Environment `portfolio-aws` and OIDC. Configure the IAM role and a trusted dedicated runner in a private deployment mirror first (never attach one to this public portfolio).
- `.gitlab-ci.yml`: optional API test pipeline for a GitLab mirror (not an AWS deployment workflow).
- Workflows are templates; inspect their results after uploading. Dependencies and third-party action references should be reviewed and updated regularly.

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

## Portfolio evidence

See [evidence checklist](docs/evidence-checklist.md), [case study template](docs/case-study.md), and [results log](docs/test-results.md). The `evidence/` directory is deliberately empty of claimed cloud or production results. Add sanitized terminal output, workflow links and screenshots from your own execution. Do not publish customer data, credentials, cloud identifiers, sensitive military material or unapproved client information.

## License

MIT. See [LICENSE](LICENSE). Review all code and verify dependencies before use. This lab is provided as-is.
