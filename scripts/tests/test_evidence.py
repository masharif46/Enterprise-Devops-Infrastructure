"""Synthetic unit fixtures for evidence validation, not live deployment evidence."""
import copy
import importlib.util
from pathlib import Path
import unittest


def load(name):
    spec = importlib.util.spec_from_file_location(name, Path(__file__).resolve().parents[1] / (name + '.py'))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


obs = load('observability_evidence')
ci = load('ci_summary')
ansible = load('ansible_recap')
aws = load('aws_summary')


def vector(*values):
    return {'status': 'success', 'data': {'resultType': 'vector', 'result': [{'value': [1, str(v)]} for v in values]}}


class ObservabilityTests(unittest.TestCase):
    def setUp(self):
        self.fixture = {k: vector(v) for k, v in {'requests_total': 100, 'request_rate': 1.2, 'error_ratio': 0, 'p95_seconds': .02, 'available_replicas': 2, 'root_requests_total': 20}.items()}
        self.fixture['up'] = vector(1, 1)

    def test_healthy_and_zero_errors(self):
        result = obs.summary(self.fixture, 10, 2)
        self.assertEqual(result['status'], 'passed')
        self.assertEqual(result['observed_root_request_counter_increase'], 10)

    def test_missing_sample(self):
        self.fixture['request_rate'] = vector()
        with self.assertRaises(ValueError): obs.summary(self.fixture, 10, 2)

    def test_nonfinite(self):
        self.fixture['p95_seconds'] = vector('NaN')
        with self.assertRaises(ValueError): obs.summary(self.fixture, 10, 2)

    def test_down_target(self):
        self.fixture['up'] = vector(1, 0)
        with self.assertRaises(ValueError): obs.summary(self.fixture, 10, 2)

    def test_one_target(self):
        self.fixture['up'] = vector(1)
        with self.assertRaises(ValueError): obs.summary(self.fixture, 10, 2)

    def test_unobserved_traffic(self):
        with self.assertRaises(ValueError): obs.summary(self.fixture, 20, 2)

    def test_insufficient_replicas(self):
        self.fixture['available_replicas'] = vector(1)
        with self.assertRaises(ValueError): obs.summary(self.fixture, 10, 2)


class CITests(unittest.TestCase):
    repo = 'example/portfolio'

    def setUp(self):
        self.run = {'workflowName': 'Portfolio CI', 'databaseId': 123, 'headSha': 'a'*40, 'headBranch': 'main', 'status': 'completed', 'conclusion': 'success', 'url': 'https://github.com/example/portfolio/actions/runs/123', 'createdAt': 'fixture', 'updatedAt': 'fixture', 'jobs': [{'name': n, 'conclusion': 'success'} for n in ci.REQUIRED]}

    def test_all_pass(self):
        self.assertTrue(ci.summarize(self.run, self.repo)['all_required_jobs_passed'])

    def test_skipped_job(self):
        self.run['jobs'][0]['conclusion'] = 'skipped'
        self.assertFalse(ci.summarize(self.run, self.repo)['all_required_jobs_passed'])

    def test_missing_job(self):
        self.run['jobs'].pop()
        self.assertFalse(ci.summarize(self.run, self.repo)['all_required_jobs_passed'])

    def test_failed_workflow(self):
        self.run['conclusion'] = 'failure'
        self.assertFalse(ci.summarize(self.run, self.repo)['all_required_jobs_passed'])

    def test_wrong_repo(self):
        with self.assertRaises(ValueError): ci.summarize(self.run, 'another/portfolio')

    def test_unrelated_workflow(self):
        self.run['workflowName'] = 'Dependabot'
        with self.assertRaises(ValueError): ci.summarize(self.run, self.repo)


class RecapTests(unittest.TestCase):
    first = 'PLAY RECAP ********\nvm : ok=5 changed=2 unreachable=0 failed=0 skipped=1 rescued=0 ignored=0\n'
    second = 'PLAY RECAP ********\nvm : ok=5 changed=0 unreachable=0 failed=0 skipped=1 rescued=0 ignored=0\n'

    def test_repeat(self):
        self.assertEqual(ansible.verify(self.first, self.second)['second_run_changes'], 0)

    def test_drift(self):
        with self.assertRaises(ValueError): ansible.verify(self.first, self.first)

    def test_failed(self):
        with self.assertRaises(ValueError): ansible.verify(self.first, self.second.replace('failed=0', 'failed=1'))

    def test_no_recap(self):
        with self.assertRaises(ValueError): ansible.verify(self.first, 'nothing')

    def test_host_set(self):
        with self.assertRaises(ValueError): ansible.verify(self.first, self.second.replace('vm :', 'another :'))


class AWSTests(unittest.TestCase):
    def setUp(self):
        self.cluster = {'cluster': {'status': 'ACTIVE', 'version': '1.fixture'}}
        self.nodes = {'items': [{'status': {'conditions': [{'type': 'Ready', 'status': 'True'}]}} for _ in range(2)]}
        self.deploy = {'spec': {'replicas': 2}, 'status': {'availableReplicas': 2}}
        self.pods = {'items': [{'metadata': {}, 'status': {'conditions': [{'type': 'Ready', 'status': 'True'}]}} for _ in range(2)]}
        self.release = {'info': {'status': 'deployed'}, 'version': 1}

    def test_ready(self):
        self.assertEqual(aws.summarize(self.cluster, self.nodes, self.deploy, self.pods, self.release)['ready_nodes'], 2)

    def test_unready(self):
        self.nodes['items'].pop()
        with self.assertRaises(ValueError): aws.summarize(self.cluster, self.nodes, self.deploy, self.pods, self.release)

    def test_terminating_pod(self):
        self.pods['items'][0]['metadata']['deletionTimestamp'] = 'fixture'
        with self.assertRaises(ValueError): aws.summarize(self.cluster, self.nodes, self.deploy, self.pods, self.release)
