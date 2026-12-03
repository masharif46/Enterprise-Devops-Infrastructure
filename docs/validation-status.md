# Validation status (v3)

This status reflects the reviewed local artifacts and GitHub metadata collected on December 3, 2026. Local lab evidence does not represent a production deployment or SLA. See [published evidence](../evidence/published/), [execution results](test-results.md), and the [case study](case-study.md).

| Check | Current status |
| --- | --- |
| Controlled Kubernetes pod failover | Passed locally: 123/123 requests; p95 4.94 ms; 0 s observed failure window; 4 s through rollout check |
| Prometheus metrics | Passed locally: 2/2 targets, two available replicas, 0 observed 5xx ratio; alert delivery not tested |
| Grafana dashboard | Captured and reviewed; 5xx panel axis needs correction before presentation reuse |
| Terraform validate and mock tests | Passed locally with Terraform v1.17.3; two mocked tests passed; no AWS resources created |
| GitHub Actions | Latest successful main run is [47150667605](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions/runs/47150667605). Its `validate` and `integration` jobs passed, but the run does not cover all five current required job names. |
| Ansible | Local syntax check passed. Actual role execution and idempotence remain pending on an authorized disposable VM or a current CI run. |
| Helm rollback | Pending; absent from the latest successful main run's two-job workflow |
| Real AWS deployment and cleanup | Optional; requires authorized account, credentials, budget review and manual execution |
| Case study and evidence | Updated locally; GitHub publication and review are pending |

The published failover, Prometheus, Grafana and Terraform files are selected copies of the reviewed local artifacts. The CI run is linked with its exact scope; its older two-job workflow is not represented as a pass for all current jobs. No AWS resources were created during these checks.
