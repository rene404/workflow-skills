---
name: new-feature
description: Use when the user asks to build a whole feature from a short request — "build X end to end", "implement this feature", "take this from idea to PR" — and no confirmed requirements or plan exist yet. Runs clarify → design (optional) → plan → TDD → verify → review, and stops for the user after clarifying and after planning. Do NOT use for a small isolated change or when a confirmed plan already exists — use /tdd or /plan directly.
---

## Philosophy

A feature is not done when the code works. It is done when it is planned,
tested, verified, and reviewed — in that order.

## Phases

Each phase must complete before the next begins. Do not skip phases.

A gate that needs the user ends your turn. Present what the user has to confirm and
stop; their next message is the answer. Do not assume answers and carry on, not even
in a one-shot or non-interactive session: ending the turn is how you wait, and
assumed requirements are the ones this workflow exists to catch.

---

### Phase 1 — Clarify (use `/clarify-requirements`)

Before any design or code:
- Identify ambiguities and missing requirements.
- Confirm scope, constraints, and success criteria with the user.
- Read `CONTEXT.md`, if the project has one, and the relevant source files.

**Gate:** User has confirmed the requirements summary. Until then, write no code, not even an unrelated fix you noticed: report it and ask. → Proceed to Phase 2.

---

### Phase 2 — Design (use `/design`) — optional

Use when the feature touches the data model, auth, or multiple system layers
and the architecture is not yet decided. Requirements come first: you cannot
design against a moving target.

**Gate:** Design is approved. → Proceed to Phase 2.5 or Phase 3. Skip if the architecture is already settled.

---

### Phase 2.5 — Validate domain (use `/harden-plan`) — optional

Use when the feature introduces new domain terms, changes existing ones, or the design needs stress-testing against `CONTEXT.md`.

- Challenge terminology against the existing domain model.
- Update `CONTEXT.md` inline as decisions crystallise.
- Create ADRs for hard-to-reverse, surprising decisions.

**Gate:** CONTEXT.md is updated and the design is validated. → Proceed to Phase 3. Skip if the domain is stable.

---

### Phase 3 — Plan (use `/plan`)

- Break the feature into ordered, vertical, bite-sized tasks.
- Every task has exact file paths, commands, and a done-when condition.
- Include migration tasks for schema changes.
- Every behaviour-changing task carries its own test. No separate "write the tests" task: that is a horizontal slice.

**Gate:** User has approved the plan. → Proceed to Phase 4.

---

### Phase 4 — Implement (use `/tdd`)

Execute the plan task by task using red-green-refactor:
- Write failing test → implement minimum → refactor → ready to commit.
- One task, one commit. Commit only if the user or project has authorised it; otherwise keep each task as a separately reviewable change and tell the user it is ready.
- Do not implement task N+1 until task N is green and ready to commit.

**Gate:** All plan tasks are done (committed, or ready to commit) and the full test suite is green. → Proceed to Phase 5.

---

### Phase 5 — Verify

- Run the full test suite fresh.
- Confirm the feature's observable behaviour end-to-end.
- Check for regressions.
- For schema changes: apply, roll back and re-apply the migration.

**Gate:** All verification steps pass. → Proceed to Phase 6.

---

### Phase 6 — Review (use `/review`)

- Review the full diff for correctness, tests, security, and conventions.
- Fix any High findings before declaring done.
- Address Medium findings or document why they are deferred.

**Gate:** Review verdict is APPROVE (or all High findings are fixed). → Feature is done.

---

## Shortcuts

If the user has already confirmed the requirements (in this conversation, or in a written spec they point to): start at Phase 2.
If the architecture is already decided: skip Phase 2.
If a plan already exists: start at Phase 4.
If only verification and review remain: start at Phase 5.

## Exit condition

The feature is complete when:
- [ ] All plan tasks are done (committed, or ready to commit if committing is not authorised)
- [ ] Full test suite passes, plus typecheck/lint if the project has them
- [ ] Observable behaviour is confirmed
- [ ] Review verdict is APPROVE

## Related

- `/clarify-requirements` — Phase 1 detail
- `/design` — Phase 2 detail
- `/harden-plan` — Phase 2.5 detail
- `/plan` — Phase 3 detail
- `/tdd` — Phase 4 detail
- `/review` — Phase 6 detail
- `/handoff` — if the feature spans multiple sessions
