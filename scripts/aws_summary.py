"""Summarize real AWS/Kubernetes read-only responses after a successful smoke test."""
import datetime as dt
import json
from pathlib import Path
import sys


def summarize(cluster, nodes, deploy, pods, release):
    c = cluster['cluster']
    ready_nodes = [n for n in nodes['items'] if any(x['type'] == 'Ready' and x['status'] == 'True' for x in n['status']['conditions'])]
    ready_pods = [p for p in pods['items'] if not p['metadata'].get('deletionTimestamp') and any(x['type'] == 'Ready' and x['status'] == 'True' for x in p['status'].get('conditions', []))]
    desired = deploy['spec']['replicas']
    available = deploy['status'].get('availableReplicas', 0)
    if c['status'] != 'ACTIVE' or len(ready_nodes) < 2 or desired < 2 or available < desired or len(ready_pods) < desired or release['info']['status'] != 'deployed':
        raise ValueError('EKS, ready nodes, replicas or Helm release did not meet verification criteria')
    return {'status': 'passed', 'checked_at_utc': dt.datetime.now(dt.timezone.utc).isoformat(), 'provider': 'AWS', 'cluster_status': c['status'], 'kubernetes_version': c['version'], 'ready_nodes': len(ready_nodes), 'desired_replicas': desired, 'available_replicas': available, 'ready_pods': len(ready_pods), 'helm_revision': release['version'], 'smoke_test': 'passed (run by aws-lab.sh before summary)', 'cleanup_verified': False, 'note': 'Live sandbox snapshot only; no AZ failure or production uptime claim. Verify cleanup separately.'}


if __name__ == '__main__':
    root = Path(sys.argv[1])
    result = summarize(*(json.loads((root / (name + '.json')).read_text()) for name in ('cluster','nodes','deployment','pods','helm')))
    Path(sys.argv[2]).write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, indent=2))
