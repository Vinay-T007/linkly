#!/usr/bin/env bash
set -euo pipefail
base=${1:-http://127.0.0.1:8000}
curl -fsS --retry 10 --retry-connrefused --retry-delay 1 "$base/readyz"; echo
code=$(curl -fsS -X POST "$base/links" -H 'Content-Type: application/json' \
  -d '{"url":"https://example.com"}' | python3 -c 'import sys,json;print(json.load(sys.stdin)["code"])')
status=$(curl -s -o /dev/null -w '%{http_code}' "$base/$code")
[[ $status == 307 ]] && echo "PASS ($code)" || { echo "FAIL: $status"; exit 1; }
