# Optional real AWS infrastructure and application workflows

**AWS deployment is not needed for public CI. This guide is for an authorized, dedicated, billable AWS sandbox only.** Use [AWS local guide](aws-guide.md) for the simpler local process with a reviewed saved plan. The public portfolio jobs do not create AWS resources, and both cloud workflows intentionally skip public repositories.

## Private deployment mirror and bootstrap

1. Create a separate private GitHub repository with restricted collaborators; copy reviewed code into it. Use protected `main` and configure GitHub environments `portfolio-aws-infra` and `portfolio-aws`. Restrict environment branches to main; configure required reviewers/approval where your GitHub plan supports it. Do not allow untrusted PR workflows access to the private deployment runner.
2. In a dedicated AWS sandbox, set budget alerts, quotas and expiration/cleanup procedures. Budgets are not a guaranteed hard cap. Use a trusted provisioning administrator to pre-create an S3 state bucket with block-public-access, encryption, versioning and tightly scoped access. Choose a unique state key such as `portfolio/dev/terraform.tfstate`. State can contain sensitive data. Never put state, plans, credentials or private logs in the public repository.
3. Set up the existing GitHub OIDC provider `token.actions.githubusercontent.com` with audience `sts.amazonaws.com`. Create a **separate provisioning role** whose trust permits only the exact private repo and `environment:portfolio-aws-infra` subject. Restrict permissions to resources needed for this lab and the remote state prefix and lockfile; IAM/EKS creation privileges are powerful, so isolate this role in the sandbox account. For the 90-minute infrastructure job, configure a role maximum session duration of at least 7200 seconds. No long-lived AWS access keys are needed. Do not reuse this provisioning role for application deployment.
4. Create the environment variables below in `portfolio-aws-infra`.

| Variable | Meaning |
| --- | --- |
| `AWS_ACCOUNT_ID` | Exact authorized 12-digit sandbox AWS account |
| `AWS_REGION` | Selected region with at least two available zones |
| `AWS_TERRAFORM_ROLE_ARN` | Restricted provisioning role ARN |
| `AWS_STATE_BUCKET` | Pre-created protected S3 state bucket in the selected region |
| `AWS_STATE_KEY` | Unique lab state object key |
| `AWS_LAB_NAME` | Optional unique name; defaults to `portfolio-devops` |
| `EKS_VERSION` | Confirm standard-support Kubernetes version in region |
| `EKS_API_CIDRS` | JSON array of actual trusted public CIDRs, e.g. `["YOUR_PUBLIC_IP/32"]`; replace placeholder |
| `DEPLOY_REPOSITORY` | Optional exact private owner/repository (only if enabling app CD identity) |
| `GITHUB_OIDC_PROVIDER_ARN` | Existing AWS OIDC provider ARN, required if `DEPLOY_REPOSITORY` is set |

Use an IAM role with scoped S3 `ListBucket`, state object Get/Put and lockfile Get/Put/Delete permissions per the Terraform S3 backend documentation, plus the necessary lab resource creation/describe/delete permissions. Confirm account and region before allowing apply. Terraform 1.10.5 uses S3 lockfiles; keep state bucket outside the lab's Terraform resources. Use a dedicated state key per lab, and never operate simultaneously using local state and this backend.

## Provision with the manual AWS workflow

In the private mirror Actions tab choose **Optional AWS infrastructure (private sandbox)** and run from `main`:

| Operation | Required exact confirmation | Effect |
| --- | --- | --- |
| `plan` | `PLAN-LAB` | Real AWS provider plan; no resource apply |
| `apply` | `APPLY-LAB` | Generate fresh plan and apply to sandbox (billable) |
| `destroy-plan` | `DESTROY-PLAN-LAB` | Plan teardown |
| `destroy` | `DESTROY-LAB` | Generate fresh destroy plan and apply |

Review `plan` before approving `apply`; review `destroy-plan` before approving `destroy`. Each operation creates a fresh plan so a later run can differ from the reviewed output if code or resources changed. Use the local reviewed saved-plan procedure if you require exact approval of the plan file. The workflow uses OIDC short-lived credentials, validates the account, and serializes cloud operations. It does not upload plan/state artifacts. Do not copy any sensitive private log into the public repository.

The infrastructure workflow does not create the optional SSH Ansible VM; use the local variable/inventory path if you need that test. The provisioning IAM principal is the initial EKS administrator. Have an authorized cluster administrator bootstrap a named `portfolio` namespace, verify network access and configure a trusted operator identity before using the deployment workflow. If you used a GitHub-only provisioning role, arrange explicit, separately authorized administrator access to the EKS cluster; don't broaden OIDC trust or expose the endpoint to solve access errors.

## Deploy the application

The separate **Deploy to optional AWS lab** workflow requires the private repository, an isolated trusted Linux x64 runner labeled `portfolio-aws`, and Docker, AWS CLI, Helm, kubectl, curl and Trivy. Give the runner authorized private connectivity or its known egress CIDR; never attach it to the public repo. Set `portfolio-aws` variables `AWS_ACCOUNT_ID`, `AWS_REGION`, `EKS_CLUSTER`, `ECR_REPOSITORY`, `AWS_DEPLOY_ROLE_ARN`, `MONITORING_ENABLED=false` from actual Terraform outputs. A trusted admin must create the namespace first. The Terraform-created deploy identity permits namespace-scoped Kubernetes editing and ECR push; optional monitoring requires extra CRD permissions and is off by default. See [AWS guide](aws-guide.md).

Dispatch the app deployment manually from main after the main CI security and integration jobs pass. The workflow rebuilds and scans the image, pushes to ECR, uses temporary authentication/kubeconfig and verifies the Helm rollout and API smoke checks. Record only sanitized, authorized results.

## Clean up and verify

Uninstall the app and any optional monitoring releases/resources outside Terraform. Review a destroy plan and dispatch destroy. Confirm EKS, EC2, ECR, NAT, EIP, EBS and other billable resources are removed, including resources created outside the Terraform configuration. The remote state bucket and OIDC identities are external prerequisites and not deleted by this lab. Review billing separately. A successful workflow alone does not prove all charges have stopped.

References: [GitHub OIDC for AWS](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws), [Terraform S3 backend](https://developer.hashicorp.com/terraform/language/backend/s3), [EKS pricing](https://aws.amazon.com/eks/pricing/).
