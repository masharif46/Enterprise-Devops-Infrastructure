#!/usr/bin/env bash
# Actual role execution on explicitly authorized disposable remote VM(s).
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
: "${ANSIBLE_INVENTORY:?Set ANSIBLE_INVENTORY to the absolute path to your reviewed disposable VM inventory}"
if [[ "$ANSIBLE_INVENTORY" != /* ]]; then
  echo 'ANSIBLE_INVENTORY must be an absolute path.' >&2
  exit 2
fi
if [[ ! -f "$ANSIBLE_INVENTORY" ]]; then
  echo "Ansible inventory not found: $ANSIBLE_INVENTORY" >&2
  echo 'Create and review ansible/inventory/hosts.yml as described in ansible/README.md.' >&2
  exit 2
fi
[[ "${CONFIRM_ANSIBLE_LAB:-}" == YES ]] || { echo 'Set CONFIRM_ANSIBLE_LAB=YES only after confirming all inventory targets are authorized disposable VMs.' >&2; exit 1; }
if ! command -v ansible-playbook >/dev/null 2>&1; then
  echo 'ansible-playbook was not found. Activate the environment where ansible-core is installed or install ansible/requirements.txt.' >&2
  exit 127
fi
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
