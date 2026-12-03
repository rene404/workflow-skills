# AGENTS.md — workflow-skills contributor guide

This file is the source of truth for agent work in this repository.

`workflow-skills` is a methodology plugin: it ships skills (behavior-shaping markdown), a Claude Code plugin manifest, and a session-start hook that injects the project's router. Claude Code is the only supported harness.

## Goals

- **Stack-agnostic.** Skills must work for any project (FastAPI, Rails, Next.js, Rust CLI, anything). If a skill references one stack, generalise it.
- **Methodology only.** Concrete agent playbooks, project-specific prompts, and file-scoped instructions belong in consuming projects, not here.
- **One skill = one job.** No skill should overlap with another. If two skills both match a request, the descriptions are wrong.
- **Behavior over prose.** Skills exist to change agent behavior. If a skill doesn't measurably change what the agent does, delete it. A fixed output structure counts as a change, but say so: the README lists such skills separately from those that change what the agent finds or does.

## Repository layout

- `skills/` — methodology skills (one folder per skill, each containing `SKILL.md` + optional `references/`)
- `.claude/skills/write-skill/` — contributor tool for adding a skill here; not shipped
- `skills/using-template/` — router skill template + `NEW-PROJECT-TODO.md` checklist consumers use to adopt the plugin
- `.claude-plugin/` — Claude Code plugin manifest + marketplace
- `hooks/` — `session-start` (bash), `run-hook.cmd` (polyglot wrapper so it also runs under Git Bash on Windows), `hooks.json` (registration)
- `tests/hook-test.sh` — tests for the SessionStart hook (bash + python3); run by `.github/workflows/hook-test.yml` on Ubuntu, macOS and Windows
- `examples/` — before/after transcripts showing each skill's behaviour change, the demo project they run against, `run.sh` (one headless session) and `transcript.py` (session → markdown)
- `README.md` — installation + usage docs
- `CHANGELOG.md` — releases
- `LICENSE` — MIT

## Adding or modifying a skill

1. Use the `/write-skill` skill. It is a project skill of this repo (`.claude/skills/write-skill/`), not shipped with the plugin.
2. Frontmatter must include:
   - `name` — kebab-case, matches the folder name
   - `description` — one paragraph; it is what the agent reads when selecting a skill. Open with a concrete action or the trigger itself, not an abstract category ("Methodology for…"): the two skills that opened that way did not trigger until rewritten. Include concrete trigger phrases the user might say. Include "Do NOT use for X" if there's a close alternative.
3. Body sections (order matters for readability):
   - A one-line philosophy or purpose statement — why this procedure exists
   - The actual methodology / procedure (numbered phases or steps)
   - Output format, if the skill produces a document or report
   - Rules and anti-patterns (at least 2-3 explicit ones)
   - Related — which skills hand off to and from this one

   Triggers and anti-triggers belong in the `description`, not in the body. The
   description is the only text the agent reads when selecting a skill; repeating
   the triggers in the body spends context on every load and changes nothing about
   which skill gets picked.
4. **No stack references** in the body. If you need an example, use `<migrate>` or "your test runner" not `alembic` or `pytest`.
5. **Test the skill** in a Claude Code session before merging. If it doesn't change observable behavior, it doesn't ship.

## Acceptance test

After changing the hook or the router template: open a clean Claude Code session, send `"plan a new feature for me: todos should support due dates"` against `examples/demo-project/`, and confirm the `plan` skill auto-triggers (`/workflow-skills:plan`; Claude Code namespaces plugin skills) and the user is asked clarifying questions before any code is written.

## What not to add

- **Stack-specific skills** (e.g., "fastapi-add-endpoint") — these belong in consuming projects.
- **Project-specific agent playbooks** — these belong in consuming projects.
- **Third-party dependencies** — the plugin must be zero-dep (bash + markdown only).
- **Multiple skills for the same job** — overlap is a bug.
- **Skills without test transcripts** — if you can't show before/after behavior change, the skill isn't pulling its weight.

## Versioning

Semver-ish:

- **Patch (`0.1.x`)** — wording fixes, doc clarifications, hook bugfixes
- **Minor (`x.y.0`)** — new skill added
- **Major (`x.0.0`)** — skill renamed/removed (consumer routers break), hook output format changed, frontmatter schema changed

Bump in `.claude-plugin/plugin.json`, `.claude-plugin/marketplace.json`, and `CHANGELOG.md` in one commit. Tag the release.

## Workflow

For non-trivial changes, the skills in this very repo apply:

1. `/plan` — sketch the change
2. `/tdd` if relevant (most skill changes don't need tests — they need transcripts)
3. Verify: open a session, run the trigger phrase, confirm behavior changed as intended
4. `/review` — your diff before opening a PR

## Definition of done

- Skill (or hook, or manifest) does what its description says
- Behavior change demonstrated in a Claude Code session (paste the transcript in the PR)
- README updated if install steps changed
- CHANGELOG updated
- Version bumped if the surface changed
