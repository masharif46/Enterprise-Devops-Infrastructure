# Portfolio evidence checklist

Reviewed local results from December 3, 2026 are available in [published evidence](../evidence/published/):

- [x] Local Kubernetes and Helm deployment, two replicas on separate worker nodes
- [x] API smoke checks
- [x] Controlled pod failure test (123/123 successful requests; p95 4.94 ms; 4 s rollout check)
- [x] Prometheus application metrics check (2/2 targets, 2 replicas, 0 observed 5xx ratio)
- [x] Grafana dashboard screenshot captured and reviewed (5xx panel axis needs correction before presentation reuse)
- [x] Terraform validate and mocked tests (2 passed; no real AWS resources)
- [x] GitHub Actions run metadata collected for run 47150667605; run succeeded, but its two jobs do not cover the current five required job names

Still to execute and publish real evidence (see [instructions](evidence-workflow.md)):

- [ ] Correct Grafana 5xx panel scaling and capture a presentation-ready screenshot
- [ ] GitHub Actions CI run with all five current required jobs passing — current latest main run is an older two-job workflow
- [ ] Ansible execution and idempotence — actual first and second recaps, second `changed=0`; local syntax check alone does not count
- [ ] Real AWS infrastructure deployment (optional, billable, authorized sandbox) — plan/apply/deploy, `make aws-evidence`, cleanup verification
- [ ] Publish case study and evidence — reviewed GitHub commit and real links
- [ ] Helm rollback evidence — not present in the latest successful main run's two-job workflow
- [x] Trivy security gate — latest successful main run's integration job generated the report and passed the configured policy step

Never publish raw credentials, Terraform state, cloud plans, target addresses, client data, or confidential infrastructure information. No production availability claim is supported by a single controlled pod test.
