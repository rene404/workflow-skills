---
name: plan
description: Write a detailed, bite-sized implementation plan before touching any code. Each task takes 2–5 minutes and has exact file paths, commands, and expected outcomes — no placeholders. Use when the user asks to plan a feature, says "before we start", wants a roadmap, or the task is complex enough that jumping straight to code would be risky. Do NOT write code while planning — present the plan first and wait for approval.
---

## Philosophy

A plan is cheap to change; code is not. Every vague step in a plan becomes a guess
during implementation.

## Output format

Produce a numbered checklist. Each task must have:

```
### N. [Task title]

**Files:** `path/to/source`, `path/to/test`
**What:** [One sentence — exactly what changes]
**Command:** [Exact verification command]
**Done when:** [Observable, binary condition]
```

No "TBD", no "as needed", no vague descriptions. If you can't write a specific file path, you don't understand the task yet — ask a clarifying question.

## Process

### 1. Understand before planning

- Read the relevant files. Do not plan from memory.
- Check `CONTEXT.md` for domain vocabulary, if the project has one — it is created
  lazily by `/harden-plan`, so many projects won't.
- If requirements are ambiguous, run `/clarify-requirements` first.

### 2. Identify the smallest safe change

- What is the minimum set of changes that delivers the requested behaviour?
- What can be deferred without breaking the delivery?
- What are the dependencies between tasks? Order them.

### 3. Write the plan

- Tasks must be **vertical slices** — each slice adds working, tested behaviour.
- Maximum 8 tasks per plan. If more are needed, split into phases.
- Include a migration task if any schema changes are required.
- Every behaviour-changing task includes its own test. No separate "write the tests" task: that is a horizontal slice.

### 4. Present and wait

- Show the complete plan.
- Do not begin implementation until the user approves.
- If the user modifies the plan, update it and confirm before starting.

## Checklist before presenting

- [ ] Every task has an exact file path (no wildcards)
- [ ] Every task has a specific verification command
- [ ] Tasks are ordered by dependency (no task assumes a later task is done)
- [ ] Schema changes have a migration task
- [ ] Every behaviour-changing task names the test that covers it
- [ ] No task is vague or deferred with "TBD"

## Anti-patterns

- Layer-by-layer plans ("all functions, then the CLI, then the tests"): nothing works until the last task.
- A verification step like "run the tests" with no exact command and no expected result.
- Starting the first task before the user approved the plan, even a "trivial" one.

## Related

- `/clarify-requirements` — clarify requirements before planning
- `/tdd` — execute the plan using red-green-refactor
