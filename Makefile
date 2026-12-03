SHELL := /bin/bash
.PHONY: test local-up smoke failover monitoring local-down validate rollback

test:
	cd application && python -m pytest -q
	python -m unittest discover -s scripts/tests -v
local-up:
	bash scripts/local-up.sh
smoke:
	bash scripts/smoke-test.sh
failover:
	bash scripts/failover-test.sh
rollback:
	bash scripts/rollback-test.sh
monitoring:
	bash scripts/install-monitoring.sh
local-down:
	bash scripts/local-down.sh
validate:
	python scripts/validate_repo.py

.PHONY: aws-plan aws-apply aws-deploy aws-destroy-plan aws-destroy
aws-plan:
	bash scripts/aws-lab.sh plan
aws-apply:
	bash scripts/aws-lab.sh apply
aws-deploy:
	bash scripts/aws-lab.sh deploy
aws-destroy-plan:
	bash scripts/aws-lab.sh destroy-plan
aws-destroy:
	bash scripts/aws-lab.sh destroy

.PHONY: metrics grafana-screenshot terraform-check ci-evidence aws-evidence
metrics:
	bash scripts/monitoring-test.sh
grafana-screenshot:
	bash scripts/monitoring-test.sh --screenshot
terraform-check:
	bash scripts/terraform-check.sh
# Supply CI_RUN_ID explicitly (and optionally GH_REPO).
ci-evidence:
	bash scripts/collect-ci-evidence.sh "$(CI_RUN_ID)"
aws-evidence:
	bash scripts/aws-lab.sh verify

.PHONY: ansible-vm-check
ansible-vm-check:
	bash scripts/ansible-vm-check.sh
