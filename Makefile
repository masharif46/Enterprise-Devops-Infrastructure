SHELL := /bin/bash
.PHONY: test local-up smoke failover monitoring local-down validate

test:
	cd application && python -m pytest -q
local-up:
	bash scripts/local-up.sh
smoke:
	bash scripts/smoke-test.sh
failover:
	bash scripts/failover-test.sh
monitoring:
	bash scripts/install-monitoring.sh
local-down:
	bash scripts/local-down.sh
validate:
	python scripts/validate_repo.py
