# Execution results (fill with actual evidence)

See [validation status](validation-status.md) and [packaging output](packaging-checks.txt) for checks actually performed when preparing this release. All remote and real AWS results below must be filled from your own executions.

| Test | Expected evidence | Measured result / actual run link | Status |
| --- | --- | --- | --- |
| API and security policy tests | `python-checks` artifact | | Pending new GitHub run |
| GitHub Actions CI | Successful run link and commit SHA | | Pending new GitHub run |
| Terraform provider validation and mocked apply | `terraform-mock-evidence` | | Pending CI; not real AWS |
| Ansible first and second runs | `ansible-execution-evidence`, second changed=0 | | Pending CI |
| Helm deployment and smoke tests | `kubernetes-helm-evidence` | | Pending CI |
| Pod failure and bounded probe | Failover JSON + rollout log | | Pending CI |
| Helm rollback | Rollback log, revision and smoke result | | Pending CI |
| Trivy image scan | `trivy-security-evidence`, review unfixed findings | | Pending CI |
| Prometheus and Grafana | `observability-evidence`, query, dashboard screenshot | | Optional manual run |
| Real AWS plan/apply | Authorized private run or sanitized local output | | Optional / pending |
| Real EKS deployment | Actual pods, Helm rollout, smoke tests | | Optional / pending |
| AWS cleanup | Verify actual resource teardown and billing | | Optional / pending |

Record exact commands, versions, commit hash, elapsed time, failures and corrective actions. A single sequential probe is not an SLA, load test or full disaster recovery test. Mocked AWS tests are not cloud deployment evidence. Do not claim a passed scan without the actual report.
