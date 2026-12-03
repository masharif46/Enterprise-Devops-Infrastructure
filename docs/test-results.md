# Execution results

The December 3, 2026 local results below are linked to reviewed artifacts in `evidence/published/`. Local tests cover this lab environment only. AWS deployment and actual Ansible VM idempotence remain pending.

| Check | Result / status | Evidence / notes |
| --- | --- | --- |
| Kubernetes and Helm local deployment | Reported passed; two ready replicas on separate workers | Original terminal log and new `make local-up` result |
| API smoke | Reported passed | Original or new smoke output |
| Controlled pod failover | Passed locally: 123/123 requests; p95 4.94 ms; 4 s deletion-to-rollout check; 25.131 s probe | [Published result](../evidence/published/failover-results.json) |
| Prometheus application metrics | Passed locally: 2/2 targets, 2 replicas, 0.0 observed 5xx ratio, 1.171 req/s, histogram p95 4.784 ms; alert rules loaded, delivery untested | [Published summary](../evidence/published/prometheus-summary.json) |
| Grafana dashboard | Captured and reviewed; 4 panels queried. 5xx panel axis displays 0–10,000%, so correct dashboard scaling before reusing screenshot for presentation | [Summary](../evidence/published/grafana-summary.json); [screenshot](../evidence/published/grafana-dashboard.png) |
| GitHub Actions CI | Passed all five required jobs on PR branch `portfolio-v3`, run 47169301456, SHA `5fdf727cfafe0851070400feac038d5910642fed`; PR #12 is awaiting merge | [Run](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47169301456); [PR](https://github.com/masharif46/Enterprise-Devops-Infrastructure/pull/12); collected metadata and artifacts remain in ignored `evidence/raw/` |
| Terraform validation and mocked tests | Passed locally with Terraform v1.17.3; config valid and both mocked tests passed; no real AWS apply | [Published output](../evidence/published/terraform-summary.txt) |
| Ansible execution and idempotence | Passed on the disposable GitHub-hosted runner; first run changed 2 items, second run changed 0; optional SSH role skipped | [Run 47169301456](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47169301456); summary and recaps in ignored `evidence/raw/` |
| Helm rollback | Passed in CI; restored revision 1 in 8 seconds, including smoke checks | [Run 47169301456](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47169301456); output in ignored `evidence/raw/` |
| Trivy security gate | Passed the fixable HIGH/CRITICAL policy. Unfixed findings remain in the full report and still need review. | [Run 47169301456](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47169301456); report in ignored `evidence/raw/` |
| Real AWS deployment | Optional / pending | Authorized plan, apply, deploy and `make aws-evidence` summary |
| AWS cleanup | Optional / pending | Successful destroy and manual checks for residual charges/resources |
| Case study | Updated with reviewed local results; branch publication pending | Commit reviewed case study and evidence |

Record the test date, environment, commit SHA, tool versions, exact outcome and any limitations. Keep raw evidence ignored; publish reviewed summaries only. See [evidence workflow](evidence-workflow.md).
