# Validation status (v2)

This revision provides independent executable jobs for previously pending external checks. It does not contain fabricated GitHub runs, cloud output, screenshots, or deployment measurements.

| Check | Execution path | Status at packaging |
| --- | --- | --- |
| API tests and security gate unit tests | `make test` | See recorded packaging output (installed dependency versions may differ from refreshed pins) |
| Repository static checks | `make validate` | See recorded packaging output |
| GitHub Actions | Push/PR or manual Portfolio CI | Awaiting new commit/runner execution |
| Terraform provider validation and mock tests | CI `terraform` job | Awaiting runner execution; no real AWS |
| Real Terraform and AWS deployment | Local account-checked scripts or private manual workflows | Requires authorized AWS sandbox, credentials, configuration and explicit approval |
| Kubernetes and Helm deployment | CI `integration` job | Awaiting runner execution |
| Ansible real playbook run and repeat check | CI `ansible` job | Awaiting disposable runner execution |
| Trivy container security scan | CI `security` job | Awaiting image build and scan; original CVE/error not confirmed |
| Monitoring | Optional manual local workflow | Awaiting runner or local lab |

The packaging runtime has no Docker daemon, Kubernetes cluster, Helm, Terraform, AWS credentials, or Ansible; internet package downloads are unavailable. Therefore the revised external workflow logic is supplied for execution after upload, not certified passing. The local Python tests use installed versions recorded in `packaging-checks.txt`, not a fresh install of the revised requirements. Confirm dependency compatibility, action references and toolchain execution in GitHub before claiming results.

Do not equate a successful mock Terraform test with real AWS provisioning or pod deletion with AZ-level disaster recovery. Update [test results](test-results.md) from actual runs.
