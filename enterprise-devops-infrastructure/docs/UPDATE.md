# Upgrade the existing public GitHub portfolio to v2

Do not create another repository or force-push. Keep the existing history. Extract the new ZIP outside the clone, then use Git (including hidden files):

```bash
git clone https://github.com/masharif46/Enterprise-Devops-Infrastructure.git
cd Enterprise-Devops-Infrastructure
git switch -c portfolio-v2
# Change this to the absolute directory of the extracted v2 project:
cp -a /path/to/extracted/enterprise-devops-infrastructure/. .
git status --short
git diff --stat
git add -A
git diff --cached --stat
git commit -m "Add independent CI jobs, deployment tests and AWS lab automation"
git push -u origin portfolio-v2
```

Open a pull request from `portfolio-v2` into `main`. Do not merge until required CI jobs pass. Review the [Actions tab](https://github.com/masharif46/Enterprise-Devops-Infrastructure/actions). GitHub triggers pull request CI automatically; if needed, choose Portfolio CI and run it manually after merging to main. Existing Dependabot PRs may need a rebase or may become obsolete after the dependency/action updates. Review them rather than merging all at once.

## What to expect

1. Five independent GitHub-hosted CI jobs run. No AWS account is needed for these jobs.
2. Open each job log to see real results. Download the artifacts `python-checks`, `terraform-mock-evidence`, `ansible-execution-evidence`, `trivy-security-evidence`, `kubernetes-helm-evidence` from the run summary. Failed jobs also try to preserve evidence.
3. If the security job fails, consult the vulnerability report or scanner log; do not disable the gate. See [CI troubleshooting](ci-troubleshooting.md).
4. The separate optional local observability workflow is manual; it can be run without AWS.
5. For a real AWS deployment, follow [AWS guide](aws-guide.md) locally or set up a separate private deployment mirror using [AWS workflow guide](aws-workflows.md). Do not attach AWS credentials or a self-hosted runner to the public portfolio.
6. Add real, sanitized workflow links and measured results to `docs/test-results.md` and `docs/case-study.md`. Test with your own environment and document your contributions.

The ZIP is a complete revised repository, not an assertion that remote workflows have already passed. A mocked Terraform test is not evidence of real AWS provisioning.
