# Authorized Linux configuration lab

Use a disposable Debian/Ubuntu or RHEL-family VM (including Amazon Linux 2023). Python and an SSH server must be installed, and the login user must have sudo privileges. Use a verified host key and an SSH agent; do not disable host key checks or store a private key in Git.

```bash
python -m pip install -r ansible/requirements.txt
cd ansible
cp inventory/hosts.example.yml inventory/hosts.yml
# Edit hosts.yml: actual IP and user, portfolio_lab_confirmed: true.
# On Ubuntu use ubuntu, on AL2023 use ec2-user.
ansible lab -m ping
ansible-playbook playbooks/site.yml --syntax-check
ansible-playbook playbooks/site.yml --check --diff
ansible-playbook playbooks/site.yml
ansible-playbook playbooks/site.yml
```

Capture both actual recaps. Expected second-run behavior is `changed=0` if the system has not drifted. Check mode is advisory and may be incomplete before packages exist. The optional SSH role requires an existing server, a main configuration that includes `/etc/ssh/sshd_config.d/*.conf`, and console access for recovery. Verify effective settings using `sudo sshd -T`; keep an existing session open when reloading. It does not disable password authentication or change firewall rules. Enable it only after reviewing the settings. The role is a small baseline, not a CIS audit or complete security hardening implementation.

## Automated CI execution

The `ansible` job of Portfolio CI installs ansible-core, checks syntax and runs the common role twice on a disposable GitHub-hosted Ubuntu VM using `inventory/ci.yml`. It checks `changed=0` and `failed=0` on the second run, and verifies the managed baseline file. The SSH role is deliberately disabled to avoid modifying runner SSH settings. `scripts/ansible-ci.sh` refuses ordinary local/self-hosted environments; use a disposable authorized VM and the inventory example for broader testing. Download `ansible-execution-evidence` from the workflow run.

For an authorized disposable VM, `ANSIBLE_INVENTORY="$PWD/ansible/inventory/hosts.yml" CONFIRM_ANSIBLE_LAB=YES make ansible-vm-check` from the repository root executes the common role twice and records actual recaps and a summary. Read [evidence workflow](../docs/evidence-workflow.md) before running.
