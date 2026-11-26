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
# planning is owned by the replacement pack now
if run "/skill:ds-plan-loop add a --dry-run flag to demo.sh; acceptance: demo.sh --dry-run prints the actions it would take and exits 0 without side effects; out of scope: anything else; write the plan now." >/dev/null 2>&1 \
  && [ -s PLAN.md ] \
  && grep -qE '^([0-9]+\.|- |#+ )' PLAN.md; then
  echo "PASS: plan scratch run"
else
  echo "FAIL: plan scratch run"; fail=1
fi
out=$(run "answer ONLY from your current skill catalog whether skills named crew-brainstorm, crew-observe and ds-plan-loop are available, in the exact form crew-brainstorm=<yes|no> crew-observe=<yes|no> ds-plan-loop=<yes|no>. Answer only about those exact names." 2>/dev/null || true)
if echo "$out" | grep -q 'crew-brainstorm=no crew-observe=yes ds-plan-loop=yes'; then
  echo "PASS: catalog probe"
else
  echo "FAIL: catalog probe (got: $out)"; fail=1
fi
exit "$fail"
