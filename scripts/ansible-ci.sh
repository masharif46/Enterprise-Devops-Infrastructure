#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# Refuse to install packages or configure services on a personal/self-hosted machine.
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted && "${RUNNER_OS:-}" == Linux ]] || { echo 'This script is for a disposable GitHub-hosted Linux runner only. See ansible/README.md for a VM lab.' >&2; exit 1; }
mkdir -p "$ROOT/evidence/raw"
export ANSIBLE_NOCOLOR=1
cd "$ROOT/ansible"
ansible --version | tee "$ROOT/evidence/raw/ansible-version.txt"
sudo -n apt-get update -qq
ansible-playbook -i inventory/ci.yml playbooks/site.yml --syntax-check
ansible-playbook -i inventory/ci.yml playbooks/site.yml | tee "$ROOT/evidence/raw/ansible-first.txt"
ansible-playbook -i inventory/ci.yml playbooks/site.yml | tee "$ROOT/evidence/raw/ansible-second.txt"
# Check actual results; a dry run or merely a syntax check is not idempotence evidence.
python3 "$ROOT/scripts/ansible_recap.py" "$ROOT/evidence/raw/ansible-first.txt" "$ROOT/evidence/raw/ansible-second.txt" "$ROOT/evidence/raw/ansible-summary.json"
sudo -n test -f /etc/portfolio-lab/baseline.conf
grep -Fx 'managed_by=ansible' /etc/portfolio-lab/baseline.conf
printf 'PASS: actual repeat playbook run completed with zero changes. Optional SSH role not executed.\n' | tee "$ROOT/evidence/raw/ansible-idempotence.txt"
