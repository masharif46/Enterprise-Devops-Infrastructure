# Complete the remaining portfolio evidence

Use the repository root. The commands below generate evidence only from actual tool responses. The local cluster is the dedicated `kind-portfolio` context, not a production cluster. Existing raw evidence is preserved. No raw logs or credentials should be pushed.

## 1. Continue your existing local lab

If your cluster and API are already running, there is no need to destroy or recreate them. Upgrade the dashboard and rules using the chart version reported in the original run (94.4.1 by default, override `MONITORING_CHART_VERSION` deliberately if necessary).

```bash
make monitoring
make metrics
```

The verifier uses temporary loopback-only port-forwards on automatically selected ports, waits for a scraped baseline, generates bounded `/` traffic, and requires both replicas' targets to be UP, an increasing counter, a positive request rate, finite p95 histogram and error ratio, at least two available replicas, and both alert rule definitions. It writes timestamped `evidence/raw/observability-*/prometheus-*.json`. Missing metrics, missing targets, or missing rules fail the command. Loaded rules are not proof of alert firing/notification delivery.

## 2. Capture the real Grafana dashboard

```bash
source .venv/bin/activate
python -m pip install -r scripts/requirements-observability.txt
python -m playwright install chromium
# If Chromium system dependencies are missing, install them on your authorized lab:
# python -m playwright install --with-deps chromium
make grafana-screenshot
```

The script re-verifies application metrics, checks the Grafana dashboard and its Prometheus data source via Grafana's API, then opens the live dashboard in headless Chromium. It reads the lab's Grafana credentials directly into process memory from the Kubernetes secret; no password is written to evidence. The PNG and a capture summary are under `evidence/raw/observability-*/`. If Grafana's UI or browser differs, the automated capture may fail rather than save a misleading login/empty screen. The actual PNG must be visually inspected before publishing.

Manual fallback: keep your current Grafana port-forward on `http://localhost:3000`, sign in, open **Portfolio API - Service Overview**, choose the last 15 minutes, generate traffic with `make metrics`, and capture your own screenshot showing all four populated panels. If the password was manually changed, use your current credentials in the browser. Do not capture the login or secret page. Prometheus `make metrics` can succeed independently of the screenshot.

## 3. GitHub Actions evidence

Push v3 as described in [UPDATE.md](UPDATE.md). Portfolio CI runs its five required jobs on push/PR. The separate Local observability and dashboard evidence workflow runs on main or by manual dispatch. Open [Actions](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions), inspect job logs and download artifacts. Do not mark CI complete if any required job fails or is skipped.

```bash
gh auth login
gh run list --repo masharif46/Enterprise-Devops-Infrastructure --workflow ci.yml
# Replace 123456789 with the actual run ID:
make ci-evidence CI_RUN_ID=123456789
```

The command queries GitHub for the exact run, downloads available artifacts under `evidence/raw/github-*`, and validates the conclusion and the five named job conclusions. A failed or incomplete run returns nonzero and retains its real summary. For a final public case study use a successful `main` run with the intended commit SHA. To investigate an error, use `gh run view RUN_ID --log-failed --repo masharif46/Enterprise-Devops-Infrastructure`; review logs for secrets before sharing. The separate observability artifact is `observability-evidence`.

## 4. Terraform mock tests (no AWS credentials or charges)

```bash
make terraform-check
```

Requires Terraform 1.10+ and network/provider registry access. This copies the committed configuration and test files into a fresh temporary directory, strips AWS and Terraform override environment variables, initializes without a backend, and runs `terraform validate` and mocked provider assertions. No real state or cloud deployment is used. The raw output is under `evidence/raw/terraform-mock-*.txt`; the CI job runs the same script. The mock tests include a rejection of an unrestricted API CIDR.

## 5. Ansible repeat execution

Preferred: run the Ansible job in Portfolio CI; it executes twice on a disposable GitHub-hosted Ubuntu runner and requires successful recaps and zero changes on the second run. Download `ansible-execution-evidence`.

For your own authorized disposable remote Linux VM, follow [Ansible setup](../ansible/README.md), configure `ansible/inventory/hosts.yml`, verify SSH host keys and review all target hosts. Then run:

```bash
python -m pip install -r ansible/requirements.txt
ANSIBLE_INVENTORY="$PWD/ansible/inventory/hosts.yml" CONFIRM_ANSIBLE_LAB=YES make ansible-vm-check
```

Do not point this at your workstation or production/client systems. The common role installs packages, starts chrony and writes a baseline file. The optional SSH role is disabled for the repeat test. The recap checker rejects failures, unreachable hosts, changed host sets, and nonzero repeat changes. It generates real first/second logs and a sanitized summary.

## 6. Optional real AWS deployment (billable)

Follow [AWS guide](aws-guide.md). Use an authorized sandbox account, temporary credentials, current supported EKS version, restricted API CIDRs, and budget alerts. AWS budgets do not impose a guaranteed cost cap. Review the saved plan and confirm explicitly; no cloud provisioning runs automatically on public GitHub pushes.

```bash
export AWS_PROFILE=your-sandbox-profile
export AWS_EXPECTED_ACCOUNT_ID=YOUR_12_DIGIT_ACCOUNT_ID
# First create and configure terraform/terraform.tfvars from the example.
make aws-plan
make aws-apply
make aws-deploy
make aws-evidence
# Review and remove the sandbox infrastructure after testing.
make aws-destroy-plan
make aws-destroy
```

`make aws-evidence` verifies the expected AWS account, active EKS cluster, at least two Ready nodes, actual Helm release, available replicas, and real smoke tests via a temporary kubeconfig. It saves an account-ID-free JSON summary. It does not create cloud resources and does not claim cleanup was verified. Preserve the Terraform state securely until cleanup. Verify the AWS console and billing for leftovers, including NAT gateways, EIPs, volumes and resources outside Terraform. The existing private OIDC workflows are optional; do not attach credentials or trusted self-hosted runners to the public repo.

## 7. Publish reviewed evidence and case study

The draft [case study](case-study.md) contains the owner's reported December 3 local results. The transcribed metrics are not a substitute for the owner's original raw file. Copy the original JSON or sanitized excerpt if desired, after inspecting it. All newer outcomes remain pending until executed.

Create an `evidence/published/` directory and copy only individually reviewed files, for example a Prometheus summary, actual Grafana screenshot, CI summary (public run link + commit), redacted Terraform recap, Ansible summary and AWS summary. Never copy the whole `evidence/raw/` tree. Do not publish secrets, AWS identifiers, state, tfvars, plans, kubeconfig, raw target URLs, customer data or sensitive military information. Add the actual dates, commit SHAs, run links and outcomes to `docs/test-results.md` and `docs/case-study.md` and check the relevant items in `docs/evidence-checklist.md`. Do not imply all checks were performed by you if they were not.

```bash
mkdir -p evidence/published
# Copy each reviewed, real evidence file from its timestamped directory by hand.
git status --short
git add docs/case-study.md docs/test-results.md docs/evidence-checklist.md evidence/published/
git diff --cached --stat
# Review staged file contents and images before committing.
git commit -m "Document measured infrastructure validation results"
git push
```

If an external check fails, preserve its diagnostics, correct the underlying issue, and rerun. Never disable the security gate, invent a screenshot or substitute mock results for a cloud deployment.
