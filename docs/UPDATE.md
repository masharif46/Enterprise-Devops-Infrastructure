# Upgrade the existing repository to v3

Keep the Git history and your local lab. Extract the ZIP outside the repository, then use Git (including hidden `.github` files):

```bash
cd ~/HostsCheap_Dev/Enterprise-Devops-Infrastructure
# Confirm the working tree is clean; commit or back up your local changes first.
git status
git switch main
git pull --ff-only
git switch -c portfolio-v3
# Replace this path with the actual extracted directory.
cp -a /path/to/extracted/enterprise-devops-infrastructure/. .
git status --short
git diff --stat
git add -A
git diff --cached --stat
git commit -m "Add live observability validation and portfolio evidence collection"
git push -u origin portfolio-v3
```

The ZIP contains no `evidence/raw/`, Terraform state, `.git` or secrets. Copying these files preserves your existing raw test evidence; it does not delete files. If you have unpublished changes to the existing case study or scripts, merge them manually rather than overwriting. Review the pull request and all CI jobs before merging into main. Do not force-push or blindly merge Dependabot updates. Run the observability workflow manually on the branch if desired (workflow must be registered on main for dispatch); it also runs on main pushes after merge. See [complete evidence workflow](evidence-workflow.md).
