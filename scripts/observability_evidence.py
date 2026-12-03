#!/usr/bin/env python3
"""Measure the actual dedicated kind lab. No external endpoint or credential output."""
import argparse
import base64
import contextlib
import datetime as dt
import json
import math
import os
from pathlib import Path
import re
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
SELECTOR = 'namespace="portfolio",service="portfolio-api"'
COUNTER = f'portfolio_http_requests_total{{{SELECTOR}}}'
RATE = f'sum(rate({COUNTER}[2m]))'
QUERIES = {
    'up': f'up{{{SELECTOR}}}',
    'requests_total': f'sum({COUNTER})',
    'request_rate': RATE,
    'error_ratio': f'(sum(rate(portfolio_http_requests_total{{{SELECTOR},status=~"5.."}}[2m])) or (0 * {RATE})) / clamp_min({RATE}, 0.001)',
    'p95_seconds': f'histogram_quantile(0.95, sum by (le) (rate(portfolio_http_request_duration_seconds_bucket{{{SELECTOR}}}[5m])))',
    'available_replicas': 'kube_deployment_status_replicas_available{namespace="portfolio",deployment="portfolio-api"}',
    'root_requests_total': f'sum(portfolio_http_requests_total{{{SELECTOR},route="/"}}) or (0 * sum({COUNTER}))',
}
REQUIRED_RULES = {'PortfolioHighErrorRate', 'PortfolioDeploymentUnavailable'}


def now():
    return dt.datetime.now(dt.timezone.utc).isoformat()


def save(path, data):
    path.write_text(json.dumps(data, indent=2, allow_nan=False) + '\n')


def k(namespace, *args):
    return subprocess.check_output(['kubectl', '--context', 'kind-portfolio', '-n', namespace, *args], text=True)


def get(url, params=None, auth=None):
    if params:
        url += '?' + urllib.parse.urlencode(params)
    headers = {'Accept': 'application/json'}
    if auth:
        headers['Authorization'] = 'Basic ' + base64.b64encode(auth.encode()).decode()
    with urllib.request.build_opener(urllib.request.ProxyHandler({})).open(urllib.request.Request(url, headers=headers), timeout=5) as response:
        return json.load(response)


@contextlib.contextmanager
def forward(namespace, service, port):
    # Let kubectl choose a free port, so an existing user's port-forward is not disturbed.
    with tempfile.TemporaryFile(mode='w+t') as log:
        proc = subprocess.Popen(['kubectl', '--context', 'kind-portfolio', '-n', namespace,
                                 'port-forward', f'svc/{service}', f':{port}', '--address', '127.0.0.1'],
                                stdout=log, stderr=subprocess.STDOUT)
        try:
            deadline = time.monotonic() + 45
            while time.monotonic() < deadline:
                log.seek(0)
                output = log.read()
                m = re.search(r'Forwarding from 127\.0\.0\.1:(\d+) ->', output)
                if m:
                    yield 'http://127.0.0.1:' + m.group(1)
                    return
                if proc.poll() is not None:
                    raise RuntimeError(f'Port-forward failed for {namespace}/{service}; check service and pod readiness.')
                time.sleep(.5)
            raise RuntimeError(f'Port-forward timed out for {namespace}/{service}')
        finally:
            if proc.poll() is None:
                proc.terminate()
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()


def query(base, expression, auth=None):
    result = get(base + '/api/v1/query', {'query': expression}, auth)
    if result.get('status') != 'success' or result.get('data', {}).get('resultType') != 'vector':
        raise ValueError('Prometheus query did not return a successful vector')
    return result


def values(result):
    vals = [float(row['value'][1]) for row in result['data']['result']]
    if not vals or not all(math.isfinite(value) for value in vals):
        raise ValueError('Metric is missing or non-finite')
    return vals


def summary(results, baseline, replicas):
    """Fail closed on absent/down targets, missing samples or unobserved test traffic."""
    v = {name: values(results[name]) for name in QUERIES}
    if len(v['up']) < replicas or not all(x == 1 for x in v['up']):
        raise ValueError('Expected all application scrape targets to be UP')
    for name in set(QUERIES) - {'up'}:
        if len(v[name]) != 1:
            raise ValueError(f'Expected exactly one sample for {name}')
    if v['available_replicas'][0] < replicas:
        raise ValueError('Not enough available API replicas')
    if v['root_requests_total'][0] <= baseline or v['request_rate'][0] <= 0:
        raise ValueError('Prometheus has not yet observed generated API traffic')
    if v['requests_total'][0] <= 0 or not 0 <= v['error_ratio'][0] <= 1 or v['p95_seconds'][0] < 0:
        raise ValueError('Unexpected metric values')
    return {
        'status': 'passed', 'checked_at_utc': now(), 'expected_replicas': replicas,
        'up_targets': len(v['up']), 'available_replicas': int(v['available_replicas'][0]),
        'observed_root_request_counter_increase': v['root_requests_total'][0] - baseline,
        'request_counter': v['requests_total'][0], 'requests_per_second': v['request_rate'][0],
        'http_5xx_ratio': v['error_ratio'][0], 'histogram_p95_seconds': v['p95_seconds'][0],
        'note': 'Prometheus histogram estimate and short-window rates; not the separate failover probe or an SLA.',
    }


def wait_baseline(prom, api, seconds):
    end = time.monotonic() + seconds
    while time.monotonic() < end:
        try:
            # Ensure the route exists and counters are available before collecting baseline.
            get(api + '/')
            return values(query(prom, QUERIES['root_requests_total']))[0]
        except (OSError, ValueError, KeyError):
            time.sleep(3)
    raise RuntimeError('No baseline application counter. Check ServiceMonitor selection and Prometheus targets.')


def verify(prom, api, out, replicas, seconds):
    baseline = wait_baseline(prom, api, seconds)
    end = time.monotonic() + seconds
    traffic = 0
    last_error = 'Waiting for scrape'
    while time.monotonic() < end:
        # Sustained bounded traffic to the dedicated local service only.
        for _ in range(5):
            get(api + '/')
            traffic += 1
            time.sleep(.4)
        try:
            results = {name: query(prom, expression) for name, expression in QUERIES.items()}
            metrics = summary(results, baseline, replicas)
            rules = get(prom + '/api/v1/rules')
            names = {rule['name'] for group in rules['data']['groups'] for rule in group['rules']}
            if rules.get('status') != 'success' or not REQUIRED_RULES <= names:
                raise ValueError('Required alert-rule definitions not loaded')
            targets = get(prom + '/api/v1/targets', {'state': 'active'})
            active = [t for t in targets['data']['activeTargets'] if t.get('labels', {}).get('namespace') == 'portfolio' and t.get('labels', {}).get('service') == 'portfolio-api']
            if targets.get('status') != 'success' or len(active) < replicas or any(t.get('health') != 'up' for t in active):
                raise ValueError('Application target health is not UP')
            metrics['generated_root_requests'] = traffic
            metrics['alert_rules_loaded'] = sorted(REQUIRED_RULES)
            metrics['alert_delivery_tested'] = False
            save(out / 'prometheus-queries.json', results)
            save(out / 'prometheus-rules.json', rules)
            save(out / 'prometheus-targets.json', targets)
            save(out / 'prometheus-summary.json', metrics)
            print(json.dumps(metrics, indent=2))
            return metrics
        except (OSError, ValueError, KeyError) as exc:
            last_error = str(exc)
            time.sleep(3)
    raise RuntimeError(f'Prometheus evidence verification timed out: {last_error}')


def screenshot(grafana, out):
    try:
        from playwright.sync_api import sync_playwright
    except ImportError as exc:
        raise RuntimeError('Install scripts/requirements-observability.txt and python -m playwright install chromium first.') from exc
    raw = json.loads(k('monitoring', 'get', 'secret', 'monitoring-grafana', '-o', 'json'))['data']
    user = base64.b64decode(raw['admin-user']).decode()
    password = base64.b64decode(raw['admin-password']).decode()
    auth = user + ':' + password
    # Verify the exact configured dashboard and its Prometheus source via Grafana itself.
    dashboard = get(grafana + '/api/dashboards/uid/portfolio-api', auth=auth)['dashboard']
    source = get(grafana + '/api/datasources/uid/prometheus', auth=auth)
    if dashboard.get('uid') != 'portfolio-api' or source.get('type') != 'prometheus':
        raise RuntimeError('Unexpected Grafana dashboard or data source')
    # Query through Grafana's real data-source proxy. No credentials written to files.
    proxy = grafana + '/api/datasources/proxy/uid/prometheus'
    panels = {p['title']: p['targets'][0]['expr'] for p in dashboard['panels'] if p.get('targets')}
    expected = {'Request rate', '5xx error ratio', 'p95 latency', 'Available replicas'}
    if not expected <= panels.keys():
        raise RuntimeError('Expected dashboard panels not found')
    for title in sorted(expected):
        values(query(proxy, panels[title], auth))
    with sync_playwright() as p:
        browser = p.chromium.launch()
        try:
            page = browser.new_page(viewport={'width': 1600, 'height': 1000}, device_scale_factor=1)
            page.goto(grafana + '/login', wait_until='domcontentloaded', timeout=60000)
            page.locator('input[name="user"]').fill(user)
            page.locator('input[name="password"]').fill(password)
            page.get_by_role('button', name=re.compile(r'log in|sign in', re.I)).click()
            page.wait_for_url(lambda url: '/login' not in url, timeout=60000)
            page.goto(grafana + '/d/portfolio-api/portfolio-api-service-overview?orgId=1&from=now-15m&to=now&kiosk', wait_until='domcontentloaded', timeout=60000)
            for title in sorted(expected):
                page.get_by_text(title, exact=True).first.wait_for(state='visible', timeout=60000)
            # Canvas-backed graphs may appear asynchronously. Do not capture a login page or empty dashboard.
            page.wait_for_function("() => document.querySelectorAll('canvas').length >= 4", timeout=60000)
            page.wait_for_timeout(3000)
            for text in ('No data', 'Query error', 'Data source not found'):
                if any(item.is_visible() for item in page.get_by_text(text, exact=True).all()):
                    raise RuntimeError(f'Grafana reports {text}; inspect dashboard before capturing.')
            page.screenshot(path=str(out / 'grafana-dashboard.png'), full_page=True, animations='disabled')
        finally:
            browser.close()
    save(out / 'grafana-summary.json', {'status': 'captured', 'checked_at_utc': now(), 'dashboard_uid': 'portfolio-api', 'data_source_uid': 'prometheus', 'queried_panels': sorted(expected), 'screenshot': 'grafana-dashboard.png', 'note': 'Review image visually and redact sensitive content before publishing.'})
    print('Captured actual Grafana dashboard screenshot. Review before publishing.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--screenshot', action='store_true')
    parser.add_argument('--timeout', type=int, default=180, choices=range(60, 601), metavar='60..600')
    args = parser.parse_args()
    if any(os.environ.get(key, default) != default for key, default in [('KUBE_CONTEXT', 'kind-portfolio'), ('NAMESPACE', 'portfolio'), ('RELEASE', 'portfolio-api')]):
        parser.error('This tool is restricted to the dedicated local kind-portfolio lab')
    out = ROOT / 'evidence/raw' / ('observability-' + dt.datetime.now(dt.timezone.utc).strftime('%Y%m%dT%H%M%S%fZ'))
    out.mkdir(parents=True, exist_ok=False)
    try:
        deployment = json.loads(k('portfolio', 'get', 'deployment', 'portfolio-api', '-o', 'json'))
        replicas = deployment['spec']['replicas']
        if replicas < 2:
            raise RuntimeError('Two or more replicas required')
        services = json.loads(k('monitoring', 'get', 'svc', '-l', 'release=monitoring', '-o', 'json'))['items']
        candidates = [s['metadata']['name'] for s in services if s['spec'].get('clusterIP') != 'None' and any(p['port'] == 9090 for p in s['spec']['ports'])]
        if len(candidates) != 1:
            raise RuntimeError('Could not identify exactly one chart-managed Prometheus service')
        with forward('monitoring', candidates[0], 9090) as prom, forward('portfolio', 'portfolio-api', 8080) as api:
            verify(prom, api, out, replicas, args.timeout)
            if args.screenshot:
                with forward('monitoring', 'monitoring-grafana', 80) as grafana:
                    screenshot(grafana, out)
    except Exception as exc:
        # Don't persist exception content from browser automation or Kubernetes secrets.
        print('FAILED: ' + type(exc).__name__ + (': ' + str(exc) if isinstance(exc, RuntimeError) else ' (see service readiness and local logs)'))
        save(out / 'status.json', {'status': 'failed', 'checked_at_utc': now(), 'error_type': type(exc).__name__})
        return 1
    save(out / 'status.json', {'status': 'passed', 'checked_at_utc': now(), 'screenshot_requested': args.screenshot})
    print(f'Evidence directory: {out.relative_to(ROOT)} (ignored by Git; review before publishing).')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
