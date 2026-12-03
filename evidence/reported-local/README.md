# Reported local lab execution — 2026-12-03

Source: the repository owner's supplied terminal transcript. This is a sanitized transcription of reported results, not a CI artifact or an independently reproduced test. The original failover JSON remains on the owner's computer under `evidence/raw/failover-20261203T155628Z.json`.

| Command / observation | Reported outcome |
| --- | --- |
| `make local-up` | Helm release `portfolio-api`, revision 1, deployed in namespace `portfolio`; two pods ready, one on each of two worker nodes |
| `make smoke` | Health, readiness and service identity endpoints responded; smoke checks passed |
| `make failover` | Active pod deleted, deployment recovered; 123 successful requests, no errors, p95 5.19 ms, no observed failure window, delete-to-rollout check 4 s, probe 25.126 s |
| `make monitoring` | `kube-prometheus-stack` 94.4.1 deployed in `monitoring`; API release upgraded to revision 2; dashboard ConfigMap created |
| Grafana port-forward and login | Owner reported successful login |

The monitoring deployment and login alone do not prove application metrics were scraped or that the dashboard rendered data. No screenshots, remote CI pass, real AWS deployment, Ansible recap or Terraform results were supplied. Obtain these with the v3 commands and add them after review. The recorded local results predate v3; rerun after changes before attributing them to a specific new commit.
