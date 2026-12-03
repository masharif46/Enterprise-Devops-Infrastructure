#!/usr/bin/env bash
# Real, billable AWS sandbox operations. Never invoked by public CI.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
OP="${1:-}"
TF_BIN="${TF_BIN:-terraform}"
case "$OP" in plan|apply|deploy|verify|destroy-plan|destroy) ;; *) echo 'Usage: AWS_EXPECTED_ACCOUNT_ID=123456789012 scripts/aws-lab.sh {plan|apply|deploy|verify|destroy-plan|destroy}'; exit 2;; esac
command -v aws >/dev/null
command -v "$TF_BIN" >/dev/null
: "${AWS_EXPECTED_ACCOUNT_ID:?Set your authorized sandbox account ID (12 digits)}"
[[ "$AWS_EXPECTED_ACCOUNT_ID" =~ ^[0-9]{12}$ ]]
ACTUAL="$(aws sts get-caller-identity --query Account --output text)"
[[ "$ACTUAL" == "$AWS_EXPECTED_ACCOUNT_ID" ]] || { echo 'Refusing: AWS account does not match the expected sandbox account.' >&2; exit 1; }
export TF_VAR_expected_account_id="$ACTUAL"
TF() { "$TF_BIN" -chdir=terraform "$@"; }
confirm() {
  local expected="$1 $ACTUAL" response
  printf 'Billable sandbox operation. Type "%s" to continue: ' "$expected"
  read -r response
  [[ "$response" == "$expected" ]] || { echo 'Cancelled.'; exit 1; }
}
case "$OP" in
  plan|destroy-plan)
    [[ -f terraform/terraform.tfvars ]] || { echo 'Create terraform/terraform.tfvars from the example first.' >&2; exit 1; }
    TF init -input=false
    TF validate
    if [[ "$OP" == plan ]]; then
      TF plan -input=false -out=lab.tfplan
      echo 'Review this plan, then run the apply operation if approved.'
    else
      TF plan -destroy -input=false -out=destroy.tfplan
      echo 'Review this destroy plan before running destroy.'
    fi
    ;;
  apply|destroy)
    if [[ "$OP" == apply ]]; then PLAN=lab.tfplan; WORD=APPLY; else PLAN=destroy.tfplan; WORD=DESTROY; fi
    [[ -f "terraform/$PLAN" ]] || { echo 'Generate a fresh saved plan first.' >&2; exit 1; }
    TF show -no-color "$PLAN"
    confirm "$WORD"
    TF apply -input=false "$PLAN"
    rm -f "terraform/$PLAN"
    ;;
  verify)
    # Read-only verification of a previously provisioned and deployed sandbox.
    for tool in kubectl curl python3 helm; do command -v "$tool" >/dev/null; done
    REGION="$(TF output -raw region)"
    CLUSTER="$(TF output -raw cluster_name)"
    ECR="$(TF output -raw ecr_repository_url)"
    [[ "$ECR" == "$ACTUAL".dkr.ecr.* ]]
    TMP_DIR="$(mktemp -d)"
    trap 'rm -rf "$TMP_DIR"' EXIT
    export KUBECONFIG="$TMP_DIR/kubeconfig"
    aws eks describe-cluster --name "$CLUSTER" --region "$REGION" --output json > "$TMP_DIR/cluster.json"
    python3 - "$TMP_DIR/cluster.json" "$ACTUAL" <<'PYCHECK'
import json, sys
c=json.load(open(sys.argv[1]))['cluster']
assert c['arn'].split(':')[4] == sys.argv[2] and c['status'] == 'ACTIVE', 'Wrong account or EKS cluster not active'
PYCHECK
    aws eks update-kubeconfig --region "$REGION" --name "$CLUSTER" --alias portfolio-aws >/dev/null
    kubectl --context portfolio-aws get nodes -o json > "$TMP_DIR/nodes.json"
    kubectl --context portfolio-aws -n portfolio get deployment portfolio-api -o json > "$TMP_DIR/deployment.json"
    kubectl --context portfolio-aws -n portfolio get pods -l app.kubernetes.io/instance=portfolio-api -o json > "$TMP_DIR/pods.json"
    helm --kube-context portfolio-aws -n portfolio status portfolio-api -o json > "$TMP_DIR/helm.json"
    KUBE_CONTEXT=portfolio-aws bash scripts/smoke-test.sh
    mkdir -p evidence/raw
    python3 scripts/aws_summary.py "$TMP_DIR" "evidence/raw/aws-verified-$(date -u +%Y%m%dT%H%M%SZ).json"
    ;;
  deploy)
    for tool in docker trivy kubectl helm curl; do command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }; done
    REGION="$(TF output -raw region)"
    CLUSTER="$(TF output -raw cluster_name)"
    ECR="$(TF output -raw ecr_repository_url)"
    [[ "$ECR" == "$ACTUAL".dkr.ecr.* ]] || { echo 'ECR output is not in the expected account.' >&2; exit 1; }
    confirm DEPLOY
    TMP_DIR="$(mktemp -d)"
    export KUBECONFIG="$TMP_DIR/kubeconfig" DOCKER_CONFIG="$TMP_DIR/docker"
    mkdir -p "$DOCKER_CONFIG"
    trap 'rm -rf "$TMP_DIR"' EXIT
    REGISTRY="${ECR%%/*}"
    TAG="manual-$(date -u +%Y%m%d%H%M%S)-$$"
    aws ecr get-login-password --region "$REGION" | docker login --username AWS --password-stdin "$REGISTRY"
    docker build --pull --platform linux/amd64 -t "$ECR:$TAG" application
    trivy image --exit-code 1 --ignore-unfixed --severity HIGH,CRITICAL "$ECR:$TAG"
    docker push "$ECR:$TAG"
    aws eks update-kubeconfig --region "$REGION" --name "$CLUSTER" --alias portfolio-aws
    kubectl --context portfolio-aws get nodes -o wide
    kubectl --context portfolio-aws create namespace portfolio --dry-run=client -o yaml | kubectl --context portfolio-aws apply -f -
    helm upgrade --install portfolio-api helm/portfolio-api --kube-context portfolio-aws -n portfolio --set-string image.repository="$ECR" --set-string image.tag="$TAG" --wait --atomic --timeout 5m
    KUBE_CONTEXT=portfolio-aws bash scripts/smoke-test.sh
    kubectl --context portfolio-aws -n portfolio get deployment,pods,svc -o wide
    echo 'AWS deployment and smoke checks finished. Review actual results and destroy resources when done.'
    ;;
esac
