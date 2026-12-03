# Portfolio evidence checklist

Reviewed local results from December 3, 2026 are available in [published evidence](../evidence/published/):

- [x] Local Kubernetes and Helm deployment, two replicas on separate worker nodes
- [x] API smoke checks
- [x] Controlled pod failure test (123/123 successful requests; p95 4.94 ms; 4 s rollout check)
- [x] Prometheus application metrics check (2/2 targets, 2 replicas, 0 observed 5xx ratio)
- [x] Grafana dashboard screenshot captured and reviewed (5xx panel axis needs correction before presentation reuse)
- [x] Terraform validate and mocked tests (2 passed; no real AWS resources)
- [x] GitHub Actions run 47169301456 passed all five current required jobs on the portfolio branch; [PR #12](https://github.com/masharif46/Enterprise-Devops-Infrastructure/pull/12) is awaiting merge
- [x] Ansible actual repeat execution on the disposable CI runner (first `changed=2`, second `changed=0`)
- [x] Helm revision rollback in CI (revision 1 restored in 8 seconds, including smoke checks)
- [x] Trivy security gate passed its fixable HIGH/CRITICAL policy; unfixed findings remain documented in the ignored raw report

Still to execute and publish real evidence (see [instructions](evidence-workflow.md)):

- [ ] Correct Grafana 5xx panel scaling and capture a presentation-ready screenshot
- [ ] Merge the reviewed PR so the full CI result is on `main`
- [ ] Ansible idempotence on a separately authorized VM (optional; disposable CI-runner idempotence is verified)
- [ ] Real AWS infrastructure deployment (optional, billable, authorized sandbox) — plan/apply/deploy, `make aws-evidence`, cleanup verification
- [ ] Publish case study and evidence — reviewed GitHub commit and real links

Never publish raw credentials, Terraform state, cloud plans, target addresses, client data, or confidential infrastructure information. No production availability claim is supported by a single controlled pod test.
