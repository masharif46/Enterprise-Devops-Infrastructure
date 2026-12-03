#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
require kubectl; require curl
LOCAL_PORT="${PORT:-}"
if [[ -n "$LOCAL_PORT" ]]; then
  FORWARD_SPEC="$LOCAL_PORT:8080"
else
  FORWARD_SPEC=":8080"
fi
LOG="$(mktemp)"
kubectl --context "$KUBE_CONTEXT" -n "$NAMESPACE" port-forward "service/$RELEASE" "$FORWARD_SPEC" --address 127.0.0.1 >"$LOG" 2>&1 &
PID=$!
cleanup() { kill "$PID" 2>/dev/null || true; wait "$PID" 2>/dev/null || true; rm -f "$LOG"; }
trap cleanup EXIT
for i in {1..30}; do
  kill -0 "$PID" 2>/dev/null || { cat "$LOG" >&2; exit 1; }
  if [[ -z "$LOCAL_PORT" ]]; then
    LOCAL_PORT="$(sed -nE 's/^Forwarding from 127[.]0[.]0[.]1:([0-9]+) -> 8080$/\1/p' "$LOG" | head -n 1)"
  fi
  if [[ -n "$LOCAL_PORT" ]] && curl --max-time 2 -fsS "http://127.0.0.1:$LOCAL_PORT/health" >/dev/null 2>&1; then break; fi
  sleep 1
done
[[ -n "$LOCAL_PORT" ]] || { cat "$LOG" >&2; exit 1; }
grep -Fq "Forwarding from 127.0.0.1:$LOCAL_PORT -> 8080" "$LOG" || { cat "$LOG" >&2; exit 1; }
for path in health ready ''; do curl --max-time 5 -fsS "http://127.0.0.1:$LOCAL_PORT/$path"; printf '\n'; done
curl --max-time 5 -fsS "http://127.0.0.1:$LOCAL_PORT/metrics" | grep 'portfolio_http_requests_total' > /dev/null
echo 'Smoke checks passed.'
