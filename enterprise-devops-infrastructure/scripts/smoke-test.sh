#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
require kubectl; require curl
PORT="${PORT:-18080}"
LOG="$(mktemp)"
k port-forward "service/$RELEASE" "$PORT:8080" --address 127.0.0.1 >"$LOG" 2>&1 &
PID=$!
trap 'kill "$PID" 2>/dev/null || true; rm -f "$LOG"' EXIT
for i in {1..30}; do
  kill -0 "$PID" 2>/dev/null || { cat "$LOG" >&2; exit 1; }
  if grep -Fq "Forwarding from 127.0.0.1:$PORT" "$LOG" && curl --max-time 2 -fsS "http://127.0.0.1:$PORT/health" >/dev/null 2>&1; then break; fi
  sleep 1
done
grep -Fq "Forwarding from 127.0.0.1:$PORT" "$LOG" || { cat "$LOG" >&2; exit 1; }
for path in health ready ''; do curl --max-time 5 -fsS "http://127.0.0.1:$PORT/$path"; printf '\n'; done
curl --max-time 5 -fsS "http://127.0.0.1:$PORT/metrics" | grep 'portfolio_http_requests_total' > /dev/null
echo 'Smoke checks passed.'
