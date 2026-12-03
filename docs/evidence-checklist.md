# Portfolio evidence checklist

Reported from the owner's December 3, 2026 transcript (see [source description](../evidence/reported-local/README.md)); these results predate v3:

- [x] Local Kubernetes and Helm deployment, two replicas on separate worker nodes
- [x] API smoke checks
- [x] Controlled pod failure test (123/123 successful requests)
- [x] Monitoring stack installation and reported Grafana login

Still to execute and publish real evidence (see [instructions](evidence-workflow.md)):

- [ ] Prometheus application metrics verification — `make metrics`
- [ ] Actual Grafana dashboard screenshot — `make grafana-screenshot` or manual capture
- [ ] GitHub Actions CI success — all required jobs, run URL and commit SHA
- [ ] Terraform validation and mock tests — `make terraform-check` or CI artifact
- [ ] Ansible execution and idempotence — actual first and second recaps, second `changed=0`
- [ ] Real AWS infrastructure deployment (optional, billable, authorized sandbox) — plan/apply/deploy, `make aws-evidence`, cleanup verification
- [ ] Publish case study and evidence — reviewed GitHub commit and real links
- [ ] Helm rollback and Trivy security gate evidence — required for a successful CI run

Never publish raw credentials, Terraform state, cloud plans, target addresses, client data, or confidential infrastructure information. No production availability claim is supported by a single controlled pod test.
