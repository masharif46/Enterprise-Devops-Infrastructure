"""Bounded HTTP probe for the project's own service; emits measured JSON."""
import argparse
import json
import math
import time
import urllib.request

p = argparse.ArgumentParser()
p.add_argument("--url", default="http://portfolio-api:8080/health")
p.add_argument("--seconds", type=int, default=20, choices=range(1, 121), metavar="1..120")
p.add_argument("--interval", type=float, default=0.2)
a = p.parse_args()
if a.interval < 0.05 or not math.isfinite(a.interval):
    p.error("interval must be finite and at least 0.05 seconds")
start = time.monotonic()
latencies, errors = [], 0
longest_failure, failure_start = 0.0, None
while time.monotonic() - start < a.seconds:
    t = time.monotonic()
    try:
        with urllib.request.urlopen(a.url, timeout=2) as response:
            if response.status != 200:
                raise RuntimeError(response.status)
        latencies.append((time.monotonic() - t) * 1000)
        if failure_start is not None:
            longest_failure = max(longest_failure, time.monotonic() - failure_start)
            failure_start = None
    except (OSError, RuntimeError):
        errors += 1
        if failure_start is None:
            failure_start = t
    time.sleep(a.interval)
if failure_start is not None:
    longest_failure = max(longest_failure, time.monotonic() - failure_start)
count = len(latencies) + errors
latencies.sort()
print(json.dumps({"requests": count, "successful": len(latencies), "errors": errors,
                  "success_percent": round(100 * len(latencies) / count, 2),
                  "p95_success_latency_ms": round(latencies[math.ceil(len(latencies) * .95)-1], 2) if latencies else None,
                  "longest_observed_failure_window_seconds": round(longest_failure, 3),
                  "elapsed_seconds": round(time.monotonic()-start, 3)}, indent=2))
raise SystemExit(0 if latencies else 1)
