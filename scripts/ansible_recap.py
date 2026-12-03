"""Require actual successful Ansible recaps and zero changes on repeat run."""
import json
from pathlib import Path
import re
import sys


def parse(text):
    if 'PLAY RECAP' not in text:
        raise ValueError('Missing PLAY RECAP')
    hosts = {}
    for line in text.rsplit('PLAY RECAP', 1)[-1].splitlines():
        match = re.match(r'^\s*(\S+)\s*:\s+(ok=\d+.*)$', line)
        if match:
            hosts[match[1]] = {key: int(value) for key, value in re.findall(r'(\w+)=(\d+)', match[2])}
    if not hosts:
        raise ValueError('No host recap records')
    return hosts


def verify(first, second):
    a, b = parse(first), parse(second)
    if a.keys() != b.keys():
        raise ValueError('Host sets changed between playbook executions')
    for run, hosts in [('first', a), ('second', b)]:
        for host, recap in hosts.items():
            if recap.get('ok', 0) <= 0 or any(recap.get(key, -1) != 0 for key in ('unreachable', 'failed')) or any(recap.get(key, 0) for key in ('rescued', 'ignored')):
                raise ValueError(f'Unsuccessful {run} run')
            if run == 'second' and recap.get('changed', -1) != 0:
                raise ValueError('Second execution was not idempotent')
    return {'status': 'passed', 'hosts_tested': len(a), 'first_run_changes': sum(x['changed'] for x in a.values()), 'second_run_changes': 0, 'note': 'Actual repeat run on the selected lab; not a full hardening audit.'}


if __name__ == '__main__':
    try:
        result = verify(Path(sys.argv[1]).read_text(), Path(sys.argv[2]).read_text())
        Path(sys.argv[3]).write_text(json.dumps(result, indent=2) + '\n')
        print(json.dumps(result, indent=2))
    except (ValueError, KeyError, IndexError, OSError) as exc:
        raise SystemExit(str(exc)) from exc
