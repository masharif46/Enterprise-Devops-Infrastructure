#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
command -v gh >/dev/null || { echo 'Install GitHub CLI and run gh auth login.' >&2; exit 1; }
ID="${1:-}"
[[ "$ID" =~ ^[0-9]+$ ]] || { echo 'Usage: make ci-evidence CI_RUN_ID=123456789' >&2; exit 2; }
if ! gh auth status --hostname github.com >/dev/null 2>&1; then
  echo 'GitHub CLI is not authenticated for github.com. Run gh auth login or provide GH_TOKEN, then retry.' >&2
  exit 4
fi
REPO="${GH_REPO:-masharif46/Enterprise-Devops-Infrastructure}"
[[ "$REPO" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]]
DIR="evidence/raw/github-$ID-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$DIR"
gh run view "$ID" --repo "$REPO" --json databaseId,workflowName,headBranch,headSha,status,conclusion,url,jobs,createdAt,updatedAt > "$DIR/run.json"
# Store failure logs locally if available; do not auto-publish them.
if ! gh run download "$ID" --repo "$REPO" --dir "$DIR/artifacts"; then
  echo 'Some artifacts are unavailable (e.g. expired or not uploaded).' >&2
fi
python3 scripts/ci_summary.py "$DIR/run.json" "$REPO" "$DIR/summary.json"
