# Execution results

The December 3, 2026 local results below are linked to reviewed artifacts in `evidence/published/`. Local tests cover this lab environment only. AWS deployment and actual Ansible VM idempotence remain pending.

| Check | Result / status | Evidence / notes |
| --- | --- | --- |
| Kubernetes and Helm local deployment | Reported passed; two ready replicas on separate workers | Original terminal log and new `make local-up` result |
| API smoke | Reported passed | Original or new smoke output |
| Controlled pod failover | Passed locally: 123/123 requests; p95 4.94 ms; 4 s deletion-to-rollout check; 25.131 s probe | [Published result](../evidence/published/failover-results.json) |
| Prometheus application metrics | Passed locally: 2/2 targets, 2 replicas, 0.0 observed 5xx ratio, 1.171 req/s, histogram p95 4.784 ms; alert rules loaded, delivery untested | [Published summary](../evidence/published/prometheus-summary.json) |
| Grafana dashboard | Captured and reviewed; 4 panels queried. 5xx panel axis displays 0–10,000%, so correct dashboard scaling before reusing screenshot for presentation | [Summary](../evidence/published/grafana-summary.json); [screenshot](../evidence/published/grafana-dashboard.png) |
| GitHub Actions CI | Latest successful main run found: run 47150667605, SHA `b5efcff5e43e5055376759bd47f1ebad85418403`; actual run has `validate` and `integration` jobs only, so current five required job names are absent and full current-workflow coverage is not verified | [Run](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47150667605); raw metadata in ignored `evidence/raw/` |
| Terraform validation and mocked tests | Passed locally with Terraform v1.17.3; config valid and both mocked tests passed; no real AWS apply | [Published output](../evidence/published/terraform-summary.txt) |
| Ansible execution and idempotence | Syntax check passed locally; actual role execution/idempotence remains pending | Requires authorized disposable VM or a current CI run with the Ansible job |
| Helm rollback | Pending | No rollback step in the latest successful main run's two-job workflow |
| Trivy security gate | Passed in latest successful main run's integration job; CI artifact available locally under ignored raw evidence | [Run 47150667605](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47150667605); not copied into published evidence |
| Real AWS deployment | Optional / pending | Authorized plan, apply, deploy and `make aws-evidence` summary |
| AWS cleanup | Optional / pending | Successful destroy and manual checks for residual charges/resources |
| Case study | Updated with reviewed local results; branch publication pending | Commit reviewed case study and evidence |

Record the test date, environment, commit SHA, tool versions, exact outcome and any limitations. Keep raw evidence ignored; publish reviewed summaries only. See [evidence workflow](evidence-workflow.md).
