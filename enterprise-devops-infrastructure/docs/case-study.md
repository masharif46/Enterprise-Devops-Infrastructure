# Case study: Automated, Secure & Highly Available Cloud Infrastructure

**Status:** Independent portfolio lab — complete and verify before publishing as completed work.

## Problem and objective

Demonstrate reproducible infrastructure provisioning, Linux configuration, automated container deployment, service resilience, and observability using a stateless API.

## Scope and role

- Role: Senior Linux & Infrastructure Engineer (portfolio positioning)
- Environment: [Local kind / AWS sandbox / both — record actual execution]
- Personal contribution: [Explain what you personally built, modified, tested and diagnosed. Disclose AI-generated starter code as appropriate.]

## Solution

See [architecture](architecture.svg) and the code. Describe actual deployed components, design alternatives, how access is controlled, how failures were handled, and why local-first or cloud was selected. Distinguish implemented from proposed work.

## Results

Fill this only with real measurements from [test-results.md](test-results.md). Include workflow run URLs and evidence files, deployment time, second Ansible-run recap, observed errors during failover, p95 latency and rollback duration. Never claim availability, savings or business impact from an unexecuted test.

## Trade-offs and next steps

Document the stateless application, single NAT gateway, lack of full AZ-failure proof, limited hardening, cost and monitoring limitations. Explain how you would adapt the lab for a real client.

## Evidence and links

- Repository: [your public GitHub URL]
- CI run: [actual successful run URL]
- Results: [sanitized file links]
- Screenshots: [actual screenshots, if available]
