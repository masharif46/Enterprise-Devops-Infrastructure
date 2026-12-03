# Validation status (v3)

The v3 ZIP contains code and execution automation; it does not represent a completed external deployment. The owner supplied December 3, 2026 local Kubernetes, failover and monitoring installation results; these are preserved with explicit provenance under `evidence/reported-local/`.

| Check | Status at packaging |
| --- | --- |
| Local packaging tests | See [actual packaging output](packaging-checks.txt) |
| Local v2 Kubernetes / failover / Grafana login | Owner-reported successful, not reproduced here |
| GitHub Actions and Trivy | Awaiting new run; earlier failure not conclusively diagnosed without remote logs |
| Terraform validate/mock | Awaiting local CLI or CI execution |
| Ansible first/second execution | Awaiting authorized VM or CI execution |
| v3 Kubernetes/Helm | Awaiting local or GitHub runner execution |
| Prometheus metrics + rule verification | Awaiting live lab execution |
| Grafana browser capture | Awaiting live lab execution; exact UI compatibility must be tested |
| Real AWS deployment/cleanup | Requires authorized account, credentials, budget review, manual execution |
| Case study | Draft populated with reported local results; publication and newer evidence require owner review |

The packaging runtime lacks the external infrastructure executables and credentials. Python unit tests exercise synthetic response fixtures and the installed API dependencies; they are not evidence of live infrastructure or scanner execution. No fake dashboard screenshots, run links, Terraform states, cloud reports or test results are supplied. Use the public GitHub workflow links for actual statuses.
