#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
require kubectl; require python3
python3 scripts/observability_evidence.py "$@"
