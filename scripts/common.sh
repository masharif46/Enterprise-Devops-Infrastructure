#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
KUBE_CONTEXT="${KUBE_CONTEXT:-kind-portfolio}"
NAMESPACE="${NAMESPACE:-portfolio}"
RELEASE="${RELEASE:-portfolio-api}"
k() { kubectl --context "$KUBE_CONTEXT" -n "$NAMESPACE" "$@"; }
require() { command -v "$1" >/dev/null || { echo "Missing tool: $1" >&2; exit 1; }; }
