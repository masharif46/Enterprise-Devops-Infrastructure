# Security and scope

- Keep credentials, state, private keys, actual inventory, kubeconfigs and raw logs out of Git. Use temporary credentials, OIDC, verified SSH host keys and private state storage.
- Container runs non-root with a read-only root filesystem in Kubernetes, seccomp runtime default, dropped Linux capabilities, no service account token, resource limits and probes.
- Cloud worker subnets are private; EKS API public CIDRs are restricted; optional SSH VM allows a single trusted /32; ECR tags are immutable and scan-on-push is enabled.
- CI scans fixable HIGH/CRITICAL image findings. Unfixed findings still need review; a passing scan is not a security guarantee. Review pinned dependency versions, lock transitive dependencies, pin actions and image bases to verified immutable digests for a production pipeline.
- Grafana, Prometheus and the application remain private via ClusterIP and local port-forward. Do not expose unauthenticated endpoints to the internet. Add TLS, authorization and network policy before any real exposure.
- The Ansible role is a limited baseline, not a complete hardening standard. Use only authorized lab hosts. No real client, Air Force or internal network configuration is included.
- This repository is a demonstration: no compliance certification, production SLA, full disaster recovery, or real client result is implied.
