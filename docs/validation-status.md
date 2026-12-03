# Validation status (v3)

This status reflects the reviewed local artifacts and GitHub metadata collected on December 3, 2026. Local lab evidence does not represent a production deployment or SLA. See [published evidence](../evidence/published/), [execution results](test-results.md), and the [case study](case-study.md).

| Check | Current status |
| --- | --- |
| Controlled Kubernetes pod failover | Passed locally: 123/123 requests; p95 4.94 ms; 0 s observed failure window; 4 s through rollout check |
| Prometheus metrics | Passed locally: 2/2 targets, two available replicas, 0 observed 5xx ratio; alert delivery not tested |
| Grafana dashboard | Refreshed local screenshot shows the corrected 0–100% 5xx panel scale; the original capture remains available |
| Terraform validate and mock tests | Passed locally with Terraform v1.17.3; two mocked tests passed; no AWS resources created |
| GitHub Actions | All five required jobs passed on main in [run 47170793527](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47170793527) after [PR #12](https://github.com/masharif46/Enterprise-Devops-Infrastructure/pull/12) was merged |
| Ansible | Passed on the disposable GitHub-hosted runner; first run changed 2 items, second run changed 0; optional SSH role skipped |
| Helm rollback | Passed in CI; revision 1 restored in 8 seconds, including smoke checks |
| Trivy security gate | Passed the fixable HIGH/CRITICAL policy; unfixed findings remain in the full raw report |
| Real AWS deployment and cleanup | Optional; requires authorized account, credentials, budget review and manual execution |
| Case study and evidence | Published and reviewed; see the linked artifacts |

The published failover, Prometheus, Grafana and Terraform files are selected copies of the reviewed local artifacts. The CI run is linked with its exact scope; its older two-job workflow is not represented as a pass for all current jobs. No AWS resources were created during these checks.
