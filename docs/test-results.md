# Execution results

The December 3, 2026 local results below come from the owner's supplied transcript. They predate v3 and are not independently reproduced in the packaging runtime. All new remote/cloud results remain pending. See [reported evidence](../evidence/reported-local/README.md).

| Check | Result / status | Evidence to add |
| --- | --- | --- |
| Kubernetes and Helm local deployment | Reported passed; two ready replicas on separate workers | Original terminal log and new `make local-up` result |
| API smoke | Reported passed | Original or new smoke output |
| Controlled pod failover | Reported 123/123 requests; p95 5.19 ms; 4 s deletion-to-rollout check | [Transcribed metrics](../evidence/reported-local/failover-20261203T155628Z.json); owner raw JSON |
| Monitoring Helm install and Grafana login | Reported successful | Actual installation logs |
| Prometheus application metrics | Pending | `make metrics` summary; two UP targets, generated traffic, p95, rate, replicas, loaded rules |
| Grafana screenshot | Pending | `make grafana-screenshot`, inspect actual screenshot and panel metrics |
| GitHub Actions CI | Pending; earlier failure unresolved | Successful run URL and SHA; `make ci-evidence` summary |
| Terraform validation and mocked apply | Pending | `make terraform-check` or CI artifact; not real AWS |
| Ansible execution and idempotence | Pending | Actual first/second run recaps; zero changes on repeat |
| Helm rollback | Pending | `make rollback` or CI artifact |
| Trivy security gate | Pending | Actual scan and policy report; fixable HIGH/CRITICAL block |
| Real AWS deployment | Optional / pending | Authorized plan, apply, deploy and `make aws-evidence` summary |
| AWS cleanup | Optional / pending | Successful destroy and manual checks for residual charges/resources |
| Case study | Included in v3 with reported local results; publication pending | Commit reviewed case study and evidence |

Record the test date, environment, commit SHA, tool versions, exact outcome and any limitations. Keep raw evidence ignored; publish reviewed summaries only. See [evidence workflow](evidence-workflow.md).
