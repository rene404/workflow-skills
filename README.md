# workflow-skills

Stack-agnostic methodology skills for Claude Code — planning, design, TDD, systematic debugging, code review, security review, handoff — plus a workflow router template that maps task descriptions to the smallest combination of skill / agent / prompt / instruction.

A Claude Code plugin. A SessionStart hook injects your project's router into every session.

## What's in the box

- **12 skills** (in `skills/`), each measured with and without the plugin ([results and transcripts](examples/README.md)).

  These change what the agent does:
  - `plan` — bite-sized implementation plan before any code; every task gets its own test, command and "done when"
  - `tdd` — red-green-refactor in small cycles instead of all tests first, then all code
  - `diagnose` — systematic debugging loop: reproduce and watch it fail before naming a cause
  - `clarify-requirements` — requirements clarification with open questions, no suggested answers
  - `harden-plan` — stress-test a plan against project docs + create ADRs; asks instead of rewriting the plan itself
  - `new-feature` — full end-to-end orchestration (clarify → design → plan → build); stops for your answers before writing code
  - `devops` — safely change infrastructure/CI/CD/deployment: how to verify the change and how to roll it back. Triggers reliably when asked to change a CI workflow, less often on a question ("what do I change?")

  These find the same things the agent finds without them; they add a fixed structure to the output:
  - `review` — verdict, High/Medium/Low, suggested tests. Once installed, it is picked instead of Claude Code's built-in `code-review`
  - `security-review` — severity per finding and tests to add
  - `design` — acceptance criteria, out of scope, invariants, tradeoffs, hand-off to `/plan`
  - `zoom-out` — architecture health review with strengths, severity levels and next steps
  - `handoff` — handoff document with commands to resume and files to read first
- **`using-template`** — a router skill template. Copy it into your project as `.claude/skills/using-<project>/` and fill in the routing table.
- **Claude Code plugin manifest and marketplace** (`.claude-plugin/`).
- **SessionStart hook** (`hooks/session-start` + `hooks/run-hook.cmd`) that injects the router into the agent's context.

## What's NOT in the box (and why)

This plugin ships methodology only — no stack-specific agents, prompts, or instructions. The `agents/` and `prompts/` patterns are project-defined; the `using-template` skill shows you how to layer them on top.

That's a deliberate choice: agent playbooks and reusable prompts in real projects always end up referencing the specific stack (FastAPI, Rails, Vue, etc.). Shipping them generically either degrades the content (vague placeholders) or hides the assumption. Better to keep them in each consuming project, where they're tuned to that stack.

## Install

Tested with Claude Code 2.1.335. In a session:

```
/plugin marketplace add rene404/workflow-skills
/plugin install workflow-skills@workflow-skills
```

Or from a shell:

```sh
claude plugin marketplace add rene404/workflow-skills
claude plugin install workflow-skills@workflow-skills
```

The skills are namespaced by the plugin: invoke them as `/workflow-skills:plan`, `/workflow-skills:tdd`, and so on. They also trigger on their descriptions, so "plan this" picks up `plan` without the slash command. The SessionStart hook fires on `startup | clear | compact` and injects the router into context.

To try a local checkout instead, pass its path: `claude plugin marketplace add /path/to/workflow-skills`.

## Using in a project

Once installed, the skills auto-trigger on their description triggers (e.g., user says "plan this" → `/workflow-skills:plan`). To get the routing-table experience for your specific project, copy the `using-template` skill:

```sh
cd /your/project
git clone --depth 1 https://github.com/rene404/workflow-skills.git /tmp/workflow-skills
mkdir -p .claude/skills
cp -r /tmp/workflow-skills/skills/using-template .claude/skills/using-<your-project>
mv .claude/skills/using-<your-project>/NEW-PROJECT-TODO.md ./NEW-PROJECT-TODO.md
```

The router goes under `.claude/skills/` because that is where Claude Code discovers project skills; anywhere else, the hook still injects it but `/using-<your-project>` cannot be invoked.

Then work through `NEW-PROJECT-TODO.md`. It walks you through:

1. Filling in the router's "Project routes" table with your real triggers → artifact paths
2. Wiring `AGENTS.md` and `CLAUDE.md` to point at the router
3. Adding `agents/`, `prompts/`, `.github/instructions/` as needed
4. Smoke-testing the hook

## How the session-start hook works

`hooks/session-start` is a single bash script that:

1. Starts from the session's directory (`CLAUDE_PROJECT_DIR`, else the current
   directory) and walks up to the git root, like Claude Code's own skill
   discovery, so a session started in a subdirectory still finds the router. The closest
   router wins. Outside a git repo only the start directory is checked.
2. Looks for a project-local router at `.claude/skills/using-<project>/SKILL.md`
   (or, for older setups, `skills/using-<project>/SKILL.md`). If one exists, it injects that router in
   full — it has the concrete routes for that codebase. If not, it injects a slim
   fallback naming the available skills and the standard chain. The plugin's own
   `using-template` is never injected: its routing table is an empty placeholder, so
   shipping it into every session would cost context and route nothing.
3. Emits Claude Code's SessionStart JSON (`hookSpecificOutput.additionalContext`),
   registered via `hooks/hooks.json`.

`bash tests/hook-test.sh` covers the output shape, the router lookup and JSON escaping.

`hooks/run-hook.cmd` is a polyglot Unix bash + Windows `.cmd` wrapper so the hook also works under Git Bash on Windows.

This pattern is borrowed from [obra/superpowers](https://github.com/obra/superpowers); credit where due.

## Versioning

Tagged releases ([list of tags](https://github.com/rene404/workflow-skills/tags)). To pin to one, add the marketplace at that ref:

```sh
claude plugin marketplace add 'rene404/workflow-skills#<tag>'   # e.g. #v2.0.0
claude plugin install workflow-skills@workflow-skills
```

Third-party marketplaces do not auto-update by default. To pick up a new release, run `claude plugin marketplace update workflow-skills` and then `claude plugin update workflow-skills@workflow-skills`, or enable auto-update for the marketplace under `/plugin` > Marketplaces.

Breaking changes (skill renames, removed skills) get a major version bump. New skills get a minor bump. Fixes/wording get a patch bump.

## Adding a skill

To add a skill to this plugin, open a Claude Code session in this repo and use `/write-skill`. It is a project skill of this repo (`.claude/skills/write-skill/`), not part of the plugin: its steps (README list, CHANGELOG, version bump, transcript) only apply here. The conventions are in [AGENTS.md](AGENTS.md).

## Contributing

See [AGENTS.md](AGENTS.md).

## License

MIT — see [LICENSE](LICENSE).

## Acknowledgements

- [obra/superpowers](https://github.com/obra/superpowers) (MIT, Copyright (c) 2025 Jesse Vincent): the SessionStart hook pattern (`hooks/run-hook.cmd` is adapted from it), the marketplace structure, and the "skills as behavior-shaping markdown" philosophy.
- [mattpocock/skills](https://github.com/mattpocock/skills) (MIT, Copyright (c) 2026 Matt Pocock): `harden-plan` adapts the `grill-me` interview prompt and the `grill-with-docs` / `domain-modeling` approach: `CONTEXT.md` as a lazily created glossary and the three criteria for when a decision earns an ADR.
