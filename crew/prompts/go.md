---
description: Execute the approved plan one verified step at a time (ds-plan-loop)
argument-hint: "<goal or plan reference>"
---
/skill:ds-plan-loop $ARGUMENTS

Independent parallel slices? Use the swarm workflow instead of the loop:
`swarm` with args `{ "task": "<goal>", "write": true, "checks": "<command>" }`.
