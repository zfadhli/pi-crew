#!/usr/bin/env bash
# t15 smoke: model calls, opt-in. Runs against installed copies — sync ~/.pi/agent/ first.
set -euo pipefail
fail=0
here=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)
repo=$(dirname "$here")
if ! bash "$repo/tests/check.sh"; then
  echo "FAIL: drift+invariant gate"; exit 1
fi
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
cd "$d"
run(){ timeout 300 pi -p --no-session "$1"; }
printf '#!/bin/sh\necho hello\n' > demo.sh
chmod +x demo.sh
# the gesture must reach a playbook, not a /skill: indirection
if run "/plan add a --dry-run flag to demo.sh: acceptance is demo.sh --dry-run printing the actions it would take and exiting 0; out of scope is anything else." 2>/dev/null | grep -qiE 'multi-phase|playbook|ticket|ledger'; then
  echo "PASS: /plan gesture"
else
  echo "FAIL: /plan gesture"; fail=1
fi
out=$(run "answer ONLY from your current skill catalog whether skills named crew-brainstorm and crew-observe are available, in the exact form crew-brainstorm=<yes|no> crew-observe=<yes|no>. Answer only about those exact names." 2>/dev/null || true)
if echo "$out" | grep -q 'crew-brainstorm=no crew-observe=yes'; then
  echo "PASS: catalog probe"
else
  echo "FAIL: catalog probe (got: $out)"; fail=1
fi
exit "$fail"
