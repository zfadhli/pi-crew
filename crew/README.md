# crew

Superpowers-lite skills + omo-slim-style background orchestration for [Pi](https://github.com/earendil-works/pi), tuned for the opencode-go model lineup. One orchestrator (your session) + 4 background specialists:

| role | default model | thinking | duty |
|---|---|---|---|
| main session | `opencode-go/gpt-6-luna` (`/model`, `/thinking high`) | high | plan, dispatch, reconcile, review |
| `@scout` | `opencode-go/deepseek-v4.1-flash` | low | recon, docs, verification sweeps |
| `@sage` | `opencode-go/deepseek-v4.1-flash` | max | hard debugging, design review, escalation |
| `@smith` | `opencode-go/deepseek-v4.1-flash` | max | implementation (strict TDD) |
| `@lens` | `opencode-go/deepseek-v4.1-flash` | low | vision: screenshots, UI, PDFs |

Workflow: `/brainstorm` → `/plan` → `/go`. Durable per-project state lives in `.crew/` at the target repo root: `spec.md` (destination: problem, acceptance criteria, out of scope), `tickets.md` (journey + live ledger the orchestrator resumes on), `GLOSSARY.md` (vocabulary), `adr/` (gated decisions), `research/` (load-bearing recon notes). Only the main session writes `.crew/` — dispatched subagents report evidence, never write. Claims need evidence.

**Scope, after 2026-02-13 (amended by t35):** the looping skills (`crew-plan`, `crew-build`, `crew-review`, `crew-debug`, `crew-scout`, `crew-orchestrate`) are not in this repo. Planning and execution route through the installed `pi-poteto` package: the `/plan` gesture names the `multi-phase-plan` playbook, `/go` names `autonomous-run`, and `tests/check.sh` fails if a shipped `/skill:` ref names a skill that is not installed. This repo ships two skills — `crew-brainstorm` (design divergence) and `crew-observe` (image delegation) — plus the four role agents and the bootstrap contract in `extension/crew.ts`.

## Install

```bash
C=/path/to/crew
mkdir -p ~/.pi/agent/{agents,prompts,extensions}
cp $C/agents/*.md       ~/.pi/agent/agents/
mkdir -p ~/.pi/agent/skills && cp -r $C/skills/crew-* ~/.pi/agent/skills/
cp $C/prompts/*.md      ~/.pi/agent/prompts/
cp $C/extension/crew.ts ~/.pi/agent/extensions/
```

Restart Pi (or `/reload`). Verify: `/crew` lists 4 roles + models + skills.

## Models

Model IDs above were verified against the `opencode-go` provider catalog in this environment (endpoint `https://opencode.ai/zen/go/v1`, authenticated via `opencode auth`-style login → `~/.pi/agent/auth.json`). The three non-main roles share one model — the `thinking` level carries the role split.

If installing elsewhere, verify with `/model`; if `opencode-go` is absent, add a compatible endpoint to `~/.pi/agent/models.json`:

```json
{
  "providers": {
    "opencode-go": {
      "baseUrl": "<opencode-go OpenAI-compatible endpoint>",
      "api": "openai-completions",
      "apiKey": "$OPENCODE_GO_KEY",
      "models": [
        { "id": "gpt-6-luna" },
        { "id": "deepseek-v4.1-flash", "input": ["text", "image"] }
      ]
    }
  }
}
```

Endpoint/key unknown at time of writing — if opencode-go isn't OpenAI-compatible, edit the `model:` line in each `agents/*.md` to any installed provider instead (that file is the single routing table).

## Customize

- **Change a role's model or thinking level**: edit the `model:` / `thinking:` lines in `~/.pi/agent/agents/<role>.md` (orchestrator: `/model` + `/thinking`), then `/reload`. Levels are pinned per agent; a dispatch-time `thinking` param overrides only when deliberate.
- **Orchestration policy**: `~/.pi/agent/extensions/crew.ts` (the injected `crew active` block) routes `plan -> /plan` and `execute -> /go`, both poteto playbooks; proof and review stay evidence-first (each claim carries the command output that proves it).
- **Dispatch limits**: if the provider throttles, lower the slice count in a `swarm` invocation (`args.subtasks`) or add a wave-size rule to the `.crew/tickets.md` ledger prose.

## Verify (smoke)

1. `pi --extension ./extension/crew.ts -p "quote the crew system prompt section"` → `CREW-OK crew active …`
2. `/crew` → 4 roles with models, 2 skills.
3. `/go <small goal>` → runs the poteto `autonomous-run` playbook, one verified step at a time. Ledger rows land in `.crew/tickets.md` with `verify:` and `live:` fields.
4. Review gate: TWO children dispatched in one message — `sage` (Spec axis: diff vs `.crew/spec.md` + ticket acceptance) and `scout` (Standards axis: repo conventions, test quality, root-cause, secrets/debris); CRITICALs become new tickets.
5. Retro: run closes by editing the *project's* `AGENTS.md` (most severe first, diff shown) — never crew's own skills/agents.

Note: `/brainstorm` is user-gesture only (`disable-model-invocation: true`); `/plan` and `/go` are thin prompt templates that name a poteto playbook, so they work with no skill installed.

Harness: `bash tests/check.sh` (fast invariants + drift) and `bash tests/smoke.sh` (needs installed copies synced first; costs model calls).

## Layout

```
crew/
├── extension/crew.ts   # bootstrap section + /crew status (only TS)
├── agents/*.md         # role → model pins (the routing table)
├── skills/crew-*/      # 2 skills: brainstorm, observe — loops route to poteto playbooks
├── prompts/            # /brainstorm /plan /go — thin wrappers forcing the skill
└── DESIGN.md lives in the repo root
```
