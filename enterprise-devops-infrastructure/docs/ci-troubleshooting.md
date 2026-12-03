# CI troubleshooting and security policy

The original public CI failed at the Trivy image vulnerability scan; the detailed original scan output was not accessible during this revision. Therefore the root cause (a fixable CVE, a scanner failure, or a DB/network issue) is not confirmed.

## Security job

The Dockerfile uses the official Python 3.12 slim Debian trixie tag, updates installed OS packages and pip, and checks Python dependency consistency. Direct application pins were refreshed to published releases. CI rebuilds with `--pull`. Fresh dependency resolution and scanning still need to run on GitHub. Base tags and transitive dependencies can change; record image digests and resolved dependencies for a reproducible release, and review Dependabot changes.

The scan generates a full JSON report, including unfixed vulnerabilities. The separate `security_gate.py` step fails on fixable HIGH/CRITICAL findings and malformed or missing report data. The Trivy action's report-only `exit-code: '0'` is **not** a bypass: the gate is required, no `continue-on-error` is used, and scanner execution failure itself fails the job. Unfixed findings are disclosed and require review. Never create ignore entries solely to make CI green.

- A reported CVE with a fixed version: update that package/base image, rebuild and rescan. See `application/Dockerfile` or `application/requirements.txt`.
- No `trivy.json`: inspect the Trivy setup, DB download and image-build logs. Retry after a transient service outage; do not report a clean scan without data.
- Malformed/incomplete report: inspect the JSON, verify schema/targets and scanner version. The policy fails closed.

See [Trivy Action documentation](https://github.com/aquasecurity/trivy-action). For a local check with Docker, Trivy and Python installed:

```bash
mkdir -p evidence/raw
docker build --pull -t portfolio-api:local-scan application
trivy image --scanners vuln --severity UNKNOWN,LOW,MEDIUM,HIGH,CRITICAL --format json --output evidence/raw/trivy.json portfolio-api:local-scan
python3 scripts/security_gate.py evidence/raw/trivy.json
```

The optional AWS deployment script/workflow scans with the original Trivy CLI gate before pushing.

## Other jobs

- Terraform: read provider installation and validation logs. Mocked tests exercise Terraform configuration without AWS credentials. They do not check regional quotas, EKS support or real IAM permissions. Run a real sandbox plan before apply.
- Ansible: inspect first and second play recaps. A failure or nonzero `changed` count on the second run must be investigated. The disposable runner has sudo and systemd; the optional SSH role is intentionally not exercised there.
- Kubernetes: read Helm lint/render, deployment, rollout and Kubernetes events artifacts. Check runner resource limits, Docker availability, image pulls and Helm errors. `make rollback` retags the same code to exercise Helm revision rollback, not a claim of application code regression recovery. The bounded failover test measures one pod deletion, not full AZ failover.
- Observability: optional manual workflow installs the chart and queries Prometheus; chart updates can break compatibility. Inspect CRDs, ServiceMonitor selector and available memory; set a compatible chart version locally via `MONITORING_CHART_VERSION`.

If public CI is red, record the actual cause and corrective commit; only claim successful execution after rerunning and seeing passing job results. GitHub-hosted runner availability and service limits are outside the repository's control.
