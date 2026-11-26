#!/usr/bin/env bash
# t6: deterministic repo invariant + installed-copy drift gate. No model calls.
set -euo pipefail
fail=0; nodrift=0
if [ "${1:-}" = "--no-drift" ]; then nodrift=1; fi
bad(){ echo "FAIL: $1"; fail=1; }
for f in crew/skills/crew-*/SKILL.md; do
  grep -q '^name:' "$f" || bad "$f: missing name:"
  grep -q '^description:' "$f" || bad "$f: missing description:"
done
grep -q '^disable-model-invocation: true' crew/skills/crew-brainstorm/SKILL.md || bad "crew-brainstorm: missing disable-model-invocation: true"
grep -q '^disable-model-invocation:' crew/skills/crew-observe/SKILL.md && bad "crew-observe: must not carry disable-model-invocation"
for f in crew/agents/*.md; do
  grep -q '^model:' "$f" || bad "$f: missing model:"
  grep -q '^thinking:' "$f" || bad "$f: missing thinking:"
  grep -q '^skills:' "$f" || bad "$f: missing skills:"
done
if grep -rq 'opencode-go/' crew/skills/ crew/prompts/ crew/extension/; then bad "model slug outside crew/agents frontmatter"; fi
if [ -f .crew/tickets.md ] && grep -Eq '^- \[ \].*— status: done' .crew/tickets.md; then bad "tickets: open checkbox with status: done"; fi
if [ -f .crew/tickets.md ]; then
  while IFS= read -r line; do
    id="${line#*\] }"; id="${id%% *}"
    case "$line" in "- [ ]"*"— status: gap"*) bad "tickets: $id open checkbox with status: gap" ;; esac
    case "$line" in *"— verify:"*) ;; *) bad "tickets: $id missing verify:" ;; esac
    case "$line" in *"— live:"*) ;; *) bad "tickets: $id missing live:" ;; esac
  done < <(grep -E '^- \[' .crew/tickets.md)
  vocab=' pending running done blocked gap '
  while IFS= read -r w; do
    case "$vocab" in *" $w "*) ;; *) bad "tickets: status '$w' not one of pending|running|done|blocked|gap (fix the token)" ;; esac
  done < <(grep -o '— status: [A-Za-z]*' .crew/tickets.md | cut -d' ' -f3)
fi
# the bootstrap must name every role with its thinking level
for f in crew/agents/*.md; do
  n=$(sed -n 's/^name: *//p' "$f" | head -1); t=$(sed -n 's/^thinking: *//p' "$f" | head -1)
  if [ -z "$n" ] || [ -z "$t" ]; then bad "$f: missing name:/thinking: pair"; continue; fi
  grep -Eq "$n $t([^A-Za-z]|\$)" crew/extension/crew.ts || bad "crew/extension/crew.ts: missing '$n $t' from crew/agents/$n.md frontmatter (state it as '$n $t')"
done
# looping is owned by the pi-deepseek-stack package now; this repo keeps brainstorm + observe
repl=$(jq -r '.packages[]? | select(test("pi-deepseek"))' "$HOME/.pi/agent/settings.json" 2>/dev/null | head -1)
if [ -z "$repl" ]; then
  bad "replacement pack missing: pi-deepseek-stack is not in ~/.pi/agent/settings.json packages"
else
  case "$repl" in /*) p="$repl" ;; *) p="$HOME/.pi/agent/$repl" ;; esac
  [ -f "$p/skills/ds-plan-loop/SKILL.md" ] || bad "replacement pack missing: $p/skills/ds-plan-loop/SKILL.md not found"
fi
if ! grep -q 'skill:ds-plan-loop' crew/extension/crew.ts; then bad "crew/extension/crew.ts: bootstrap does not point at /skill:ds-plan-loop"; fi
if [ "$nodrift" -eq 0 ]; then
  while IFS= read -r f; do
    i="${f#crew/}"; i="${i/extension\//extensions/}"
    if [ ! -f "$HOME/.pi/agent/$i" ]; then bad "drift: missing ~/.pi/agent/$i"
    elif ! cmp -s "$f" "$HOME/.pi/agent/$i"; then bad "drift: differs ~/.pi/agent/$i"; fi
  done < <(find crew/agents crew/skills/crew-* crew/prompts crew/extension/crew.ts -type f)
fi
if [ "$fail" -eq 0 ]; then echo "check: all pass"; fi
exit "$fail"
