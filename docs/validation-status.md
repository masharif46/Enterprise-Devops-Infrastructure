# Packaging validation status

The API unit tests and static repository checks are run when assembling this starter. No AWS account, Docker daemon, Kubernetes cluster, Helm, Terraform or Ansible installation is available in the packaging environment. The CI workflows and deployment instructions are supplied for your own verification, not represented as passing external runs. See `docs/packaging-checks.txt` for the recorded checks.

Run `make test validate` locally and the GitHub Actions workflow after upload. Execute the remaining checks in a dedicated lab. Review the generated code and demonstrate your own understanding before presenting the repository as your work.
