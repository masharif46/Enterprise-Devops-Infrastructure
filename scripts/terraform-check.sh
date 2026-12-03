#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TF_BIN="${TF_BIN:-terraform}"
if ! command -v "$TF_BIN" >/dev/null 2>&1; then
  echo "Terraform executable '$TF_BIN' was not found. Install Terraform or set TF_BIN to its executable path." >&2
  exit 127
fi
mkdir -p "$ROOT/evidence/raw"
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT
# Copy only committed source files. No backend, tfvars, state, credentials, or plans.
for name in ansible-host eks github network outputs variables versions; do cp "$ROOT/terraform/$name.tf" "$DIR/"; done
mkdir "$DIR/tests"
cp "$ROOT/terraform/tests/lab.tftest.hcl" "$DIR/tests/"
# Explicitly strip cloud credentials and variable/CLI overrides for mock-only tests.
while IFS='=' read -r name _; do
  case "$name" in AWS_*|TF_VAR_*|TF_CLI_ARGS*|TF_DATA_DIR|TF_CLI_CONFIG_FILE|TF_WORKSPACE|TF_REATTACH_PROVIDERS|TF_LOG*) unset "$name";; esac
done < <(env)
export TF_IN_AUTOMATION=true TF_INPUT=false AWS_EC2_METADATA_DISABLED=true AWS_SHARED_CREDENTIALS_FILE=/dev/null AWS_CONFIG_FILE=/dev/null
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
{
  "$TF_BIN" -chdir="$DIR" version &&
  "$TF_BIN" -chdir="$DIR" fmt -recursive &&
  "$TF_BIN" -chdir="$DIR" init -backend=false -input=false -no-color &&
  "$TF_BIN" -chdir="$DIR" validate -no-color &&
  "$TF_BIN" -chdir="$DIR" test -no-color -filter=tests/lab.tftest.hcl
} 2>&1 | tee "$ROOT/evidence/raw/terraform-mock-$STAMP.txt"
