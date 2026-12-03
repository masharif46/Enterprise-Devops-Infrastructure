"""Summarize real GitHub run metadata, never fabricate a successful CI result."""
import json
from pathlib import Path
import re
import sys

REQUIRED = {
    'Python API and repository checks',
    'Terraform validation and mocked AWS tests',
    'Ansible execution and idempotence (disposable runner)',
    'Container security gate',
    'Kubernetes and Helm deployment, failover and rollback',
}


def summarize(run, repo):
    if run.get('workflowName') != 'Portfolio CI':
        raise ValueError('Select the Portfolio CI workflow, not a Dependabot or unrelated run')
    run_id = int(run['databaseId'])
    sha = run['headSha']
    if not re.fullmatch('[0-9a-f]{40}', sha):
        raise ValueError('Missing valid commit SHA')
    expected_url = f'https://github.com/{repo}/actions/runs/{run_id}'
    if run['url'].lower().rstrip('/') != expected_url.lower():
        raise ValueError('Run URL does not match the specified repository')
    jobs = {j['name']: j.get('conclusion') for j in run['jobs']}
    # Require every named job, rather than trusting an overall green status with skipped jobs.
    passed = (run['status'] == 'completed' and run['conclusion'] == 'success'
              and REQUIRED <= jobs.keys() and all(jobs[n] == 'success' for n in REQUIRED))
    return {'workflow': 'Portfolio CI', 'run_url': expected_url, 'run_id': run_id,
            'commit_sha': sha, 'branch': run['headBranch'], 'created_at': run['createdAt'],
            'updated_at': run['updatedAt'], 'status': run['status'], 'conclusion': run['conclusion'],
            'required_jobs': {name: jobs.get(name, 'missing') for name in sorted(REQUIRED)},
            'all_required_jobs_passed': passed}


if __name__ == '__main__':
    try:
        result = summarize(json.loads(Path(sys.argv[1]).read_text()), sys.argv[2])
        Path(sys.argv[3]).write_text(json.dumps(result, indent=2) + '\n')
        print(json.dumps(result, indent=2))
        if not result['all_required_jobs_passed']:
            print('CI is not yet fully successful. Inspect failed/skipped jobs and logs.', file=sys.stderr)
        raise SystemExit(0 if result['all_required_jobs_passed'] else 1)
    except (ValueError, KeyError, TypeError, IndexError, OSError) as exc:
        raise SystemExit(f'Cannot verify CI metadata: {exc}') from exc
