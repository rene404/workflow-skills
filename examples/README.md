# Examples: before/after transcripts

`AGENTS.md` asks every skill to show that it changes what the agent does. These are
real headless Claude Code sessions, each run without and with the plugin. Only local
paths and the username were replaced.

## Setup

- Model `claude-opus-5-5`. `plan.md` was recorded on Claude Code 2.1.325 (2026-11-16),
  everything else on 2.1.335 (2026-12-03).
- Project: [`demo-project/`](demo-project/), a 45-line todo CLI with two tests. It has
  a planted bug: `pending()` returns finished todos, so one test fails. `review` and
  `security` add an uncommitted change on top (see `run.sh`).
- Each run starts from a fresh copy of the project, with user settings and plugins off
  (`--setting-sources project`). The "with" run adds `--plugin-dir <this repo>`.
- Allowed tools: read/search, `Skill`, and `python3 -m unittest`, `git status|diff|log`,
  `ls`. No edits, so a run cannot "solve" its way past the question.
- 3 runs per skill and mode (1 for the original `plan.md`). Each transcript file shows
  run 1 of each mode; the table counts all of them.

To reproduce:

```sh
bash examples/run.sh <plan|review|security|design|diagnose> <with|without> <n> [out-dir]
python3 examples/transcript.py '<title>' '<prompt>' <without.jsonl> <with.jsonl> > examples/<name>.md
```

Each session costs about $0.15–0.30.

## Results

| Skill | Prompt | Triggered (with) | Without the plugin | Behaviour change |
|---|---|---|---|---|
| [`plan`](plan.md) | "plan a new feature for me: todos should support due dates" | 3/3 | no skill | **Yes, in how the work is cut.** With the plugin, every task has its own test, an exact command and a "done when" (3/3). Without it, the plan goes layer by layer ("functions, CLI, tests, README") and has a verification command in 1/3. Both find the planted bug and wait for approval. |
| [`review`](review.md) | "review the diff" | 3/3 | built-in `code-review` in 2/3 | **Format only.** Both find the same issues: delete-by-position, id reuse, missing tests, the planted bug. With the plugin, the review has a verdict, High/Medium/Low and suggested tests (3/3). **It displaces the built-in `code-review`**, which did not trigger in any run with the plugin. |
| [`security-review`](security-review.md) | "I added an export command. is this safe?" | 3/3 | no skill (no built-in in headless mode) | **Format only.** Both find the shell injection, the unchecked write path and the missing argument. With the plugin: severity per finding and "Tests to add" (3/3, 0/3 without). |
| [`design`](design.md) | "design this before we build it: todos should belong to named lists …" | 3/3 | no skill (built-in `design` never triggered) | **Mostly format.** Both reach a similar design (a `list` field, `--list` flag, global ids, old records default). With the plugin: explicit acceptance criteria, out of scope, invariants and a tradeoffs section, then a hand-off to `/plan`. |
| [`diagnose`](diagnose.md) | "debug this: python3 todo.py list shows the todos I already finished …" | 3/3 | no skill (built-in `debug` never triggered) | **Yes, in the evidence.** Both find the inverted filter. With the plugin, the agent reproduces it, watches the existing test fail and rules out `mark_done` before claiming a cause (3/3). Without it, the cause comes from reading the code: 1/3 ran nothing at all. Costs about 60% more turns. |

### Removed after measurement

- **`verify`** (removed in 1.0.0): it triggered correctly, but Opus 5.5 already re-ran
  the tests and answered "not done" without it. The transcript is in the git history
  (tag `v0.3.0`).
- **`write-skill`** (no longer shipped since 2.0.0): it triggered 3/3 and the skills it
  produced had anti-triggers more often (2/3 vs 0/3). But its steps are this repo's
  release rules, and in a consuming project the agent had to discard them ("Those
  apply to the skills plugin's own repo, not to this project"). It is now a project
  skill of this repo, `.claude/skills/write-skill/`.

### Not measured yet

`tdd`, `clarify-requirements`, `harden-plan`, `new-feature`, `handoff`, `zoom-out`,
`devops`.

### What the numbers can't tell you

Three runs per mode on a 45-line project. On larger code, `review` and
`security-review` might find different things with and without the plugin; here they
didn't. The checks behind the counts are text matches, and one pair per skill was read
in full.
