#!/usr/bin/env bash
set -euo pipefail
# Deliberately never touches an AWS cluster.
kind delete cluster --name portfolio
