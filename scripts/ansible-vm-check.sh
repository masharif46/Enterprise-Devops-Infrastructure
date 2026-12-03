#!/usr/bin/env bash
# Actual role execution on explicitly authorized disposable remote VM(s).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${ANSIBLE_INVENTORY:?Set ANSIBLE_INVENTORY to the absolute path to your reviewed disposable VM inventory}"
[[ "$ANSIBLE_INVENTORY" == /* && -f "$ANSIBLE_INVENTORY" ]]
[[ "${CONFIRM_ANSIBLE_LAB:-}" == YES ]] || { echo 'Set CONFIRM_ANSIBLE_LAB=YES only after confirming all inventory targets are authorized disposable VMs.' >&2; exit 1; }
command -v ansible-playbook >/dev/null
OUT="$ROOT/evidence/raw/ansible-vm-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$OUT"
export ANSIBLE_NOCOLOR=1 ANSIBLE_HOST_KEY_CHECKING=True
cd "$ROOT/ansible"
ansible-playbook -i "$ANSIBLE_INVENTORY" playbooks/site.yml --list-hosts
# Check inventory and SSH host keys yourself. No SSH hardening in this automated repeat test.
ansible-playbook -i "$ANSIBLE_INVENTORY" playbooks/site.yml -e enable_ssh_baseline=false --syntax-check
ansible-playbook -i "$ANSIBLE_INVENTORY" playbooks/site.yml -e enable_ssh_baseline=false | tee "$OUT/first.txt"
ansible-playbook -i "$ANSIBLE_INVENTORY" playbooks/site.yml -e enable_ssh_baseline=false | tee "$OUT/second.txt"
python3 "$ROOT/scripts/ansible_recap.py" "$OUT/first.txt" "$OUT/second.txt" "$OUT/summary.json"
