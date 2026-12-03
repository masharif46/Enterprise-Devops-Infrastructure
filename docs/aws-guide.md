# Optional AWS sandbox deployment

**Cost warning:** EKS, nodes, NAT gateway, storage, public IPv4 and logs can incur charges. Use a dedicated sandbox and budget alerts, confirm quotas/region availability, and review [EKS pricing](https://aws.amazon.com/eks/pricing/) and [VPC pricing](https://aws.amazon.com/vpc/pricing/). Budgets are alerts, not a guaranteed spending cap. Do not enable this for a portfolio just to collect screenshots if you cannot afford the resources. The local path demonstrates the workflow without AWS fees.

## 1. Prepare

Install Terraform 1.10+ or compatible OpenTofu, AWS CLI v2, Docker, Helm, and kubectl (compatible with the cluster version). Authenticate to AWS with a temporary/SSO administrator identity in the sandbox; verify `aws sts get-caller-identity`. The operator must be allowed to create VPC, EKS, EC2, IAM, ECR and logs. No access keys are stored here.

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
aws eks describe-cluster-versions --region ap-southeast-1
# Edit terraform.tfvars: supported version, region and actual trusted public /32 IP.
terraform fmt -recursive
terraform init
terraform validate
terraform plan -out lab.tfplan
# Read the plan and confirm expected paid resources before applying.
terraform apply lab.tfplan
```

OpenTofu: use `tofu` in place of `terraform` consistently, never run both against concurrent state. Keep the provider lock file in version control after successful initialization and audit changes. State is local for this isolated single-user lab; back it up securely, never publish it or commit a plan. Team/production use requires a protected remote backend and locking.

The cluster API is public only to configured trusted CIDRs and also accessible privately. Use the same IAM principal that created the cluster for initial admin access. Use a dedicated kubeconfig to avoid modifying other contexts.

```bash
export KUBECONFIG="$HOME/.kube/portfolio-aws-lab.kubeconfig"
mkdir -p "$HOME/.kube"
REGION=$(terraform output -raw region)
CLUSTER=$(terraform output -raw cluster_name)
ECR=$(terraform output -raw ecr_repository_url)
aws eks update-kubeconfig --region "$REGION" --name "$CLUSTER" --alias portfolio-aws
kubectl --context portfolio-aws get nodes -o wide
cd ..
```

## 2. Account-checked local automation (alternative to the manual commands)

Set your SSO profile / temporary credentials and your exact authorized sandbox account ID. The script validates AWS identity and uses saved Terraform plans. Run these from the repository root after editing `terraform/terraform.tfvars`:

```bash
export AWS_PROFILE=your-sandbox-profile
export AWS_EXPECTED_ACCOUNT_ID=YOUR_12_DIGIT_SANDBOX_ACCOUNT_ID
make aws-plan
# Inspect the plan; next command requires explicit typed confirmation.
make aws-apply
make aws-deploy
make aws-evidence
# Once finished, clean up any optional releases/resources installed outside Terraform.
make aws-destroy-plan
make aws-destroy
```

Use `TF_BIN=tofu` if you intentionally use a compatible OpenTofu release. Keep the same state backend/engine for the entire lab. Do not run the local-state process against the same resources as the remote-state workflow. The automated app deploy uses a temporary kubeconfig and Docker config; use the manual dedicated kubeconfig instructions to inspect or uninstall later. The AWS identity check does not itself grant authorization or cap spending.

## 3. Manual deploy

```bash
REGISTRY="${ECR%%/*}"
TAG="manual-$(date -u +%Y%m%d%H%M%S)"
aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"
docker build --platform linux/amd64 -t "$ECR:$TAG" application
trivy image --exit-code 1 --ignore-unfixed --severity HIGH,CRITICAL "$ECR:$TAG"
docker push "$ECR:$TAG"
docker logout "$REGISTRY"
kubectl --context portfolio-aws create namespace portfolio --dry-run=client -o yaml | kubectl --context portfolio-aws apply -f -
helm upgrade --install portfolio-api helm/portfolio-api --kube-context portfolio-aws --namespace portfolio --set-string image.repository="$ECR" --set-string image.tag="$TAG" --wait --atomic --timeout 5m
KUBE_CONTEXT=portfolio-aws make smoke
kubectl --context portfolio-aws -n portfolio get pods -o wide
```

The worker AMI uses x86_64. On ARM machines use the `--platform` build above and ensure cross-architecture Docker support. Optionally install monitoring with `KUBE_CONTEXT=portfolio-aws make monitoring` as cluster admin; consider larger nodes and additional costs. The app is reachable only via a controlled port-forward by default. This project does not create a public ALB, TLS domain, RDS or S3 data integration.

## 4. Optional GitHub OIDC CD (private deployment repository only)

Do not attach a self-hosted runner to the public portfolio repository. Instead create a private deployment mirror with restricted collaborators, a dedicated ephemeral/isolated Linux x64 runner tagged `portfolio-aws`, and tools AWS CLI, Docker, Trivy, Helm, kubectl and curl. Restrict the runner egress to known addresses and include its public /32 in `api_cidrs` (or use private connectivity). Set up the GitHub environment `portfolio-aws`, allow deployments from main only, enable required reviewers if available, and use branch protection. See [GitHub OIDC for AWS](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws).

Create or identify the AWS OIDC provider for `https://token.actions.githubusercontent.com` with audience `sts.amazonaws.com`. Set `github_repository` to the PRIVATE mirror owner/name and `github_oidc_provider_arn` to the existing provider ARN in `terraform.tfvars`. Review and apply the resulting plan. The created role is bound to that exact repo/environment and has ECR push permissions plus EKS DescribeCluster; the EKS access entry grants edit rights only within namespace `portfolio`. A trusted admin must pre-create that namespace. The deploy workflow intentionally keeps monitoring resources off by default. If deploying with monitoring enabled, grant narrowly scoped Kubernetes RBAC for ServiceMonitor/PrometheusRule and confirm CRDs already exist; otherwise use the admin/manual monitoring install.

Set GitHub **environment variables** (not long-lived secrets):

| Name | Value |
| --- | --- |
| AWS_ACCOUNT_ID | Authorized 12-digit sandbox account ID |
| AWS_REGION | `terraform output -raw region` |
| EKS_CLUSTER | `terraform output -raw cluster_name` |
| ECR_REPOSITORY | `terraform output -raw ecr_repository_url` (full URL) |
| AWS_DEPLOY_ROLE_ARN | `terraform output -raw github_role_arn` |
| MONITORING_ENABLED | `false` unless namespace RBAC/CRDs prepared |

In the private mirror, manually dispatch `Deploy to optional AWS lab` from main. Check the job log, image tag and Helm revision. The workflow uses short-lived OIDC credentials. Keep the public repo for cloud-free CI only.

## 5. Optional Ansible VM

Set `enable_ansible_host = true`, `ansible_key_name` to a pre-existing regional EC2 key pair, and `ansible_ssh_cidr` to a trusted public IPv4 /32. Apply only after reading the cost and security changes. The VM has an encrypted root disk and IMDSv2 required, and SSH is restricted to that address. Obtain `terraform output -raw ansible_public_ip` and configure `ansible/inventory/hosts.yml` using the example. Follow the [Ansible guide](../ansible/README.md). Avoid exposing passwords or SSH keys.

## 6. Cleanup (essential)

Remove lab monitoring and app releases before infrastructure teardown if they were installed. These operations target only the dedicated context:

```bash
helm --kube-context portfolio-aws -n portfolio uninstall portfolio-api
# Only if installed:
helm --kube-context portfolio-aws -n monitoring uninstall monitoring
cd terraform
terraform plan -destroy -out destroy.tfplan
terraform apply destroy.tfplan
```

Destroy is intentionally manual and includes deleting ECR images in the lab repository. Check the AWS console for clusters, node groups/instances, NAT gateways, EIPs, EBS volumes, log groups and other leftover resources, including resources created outside Terraform. Review billing after cleanup. Keep sanitized evidence, not state. Remove the isolated kubeconfig only after confirming teardown.

## Trade-offs and limitations

Two availability zones and private EKS nodes are used, but the single NAT gateway is a single point of failure and workers are not guaranteed to occupy distinct zones. No production multi-AZ or regional DR guarantee is claimed. Cluster bootstrap admin is appropriate for a sandbox; replace it with explicit admin roles in production. CNI permissions are attached to the node role for lab simplicity; production deployments should separate workload/CNI permissions using appropriate pod identities. No production data, external alert routing, ALB controller, database or persistent app storage is configured.

`make aws-evidence` performs read-only EKS, Kubernetes and Helm verification plus smoke checks, writing a sanitized summary to `evidence/raw/`. Run only after real deployment. Verify cleanup separately. See [evidence workflow](evidence-workflow.md).
