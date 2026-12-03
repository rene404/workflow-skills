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
- 3 runs per skill and mode, 12 turns at most. Each transcript file shows run 1 of each
  mode; the tables count all of them. `plan.md` is the original single run from 2026-11-16.
- All tools are read-only except in `tdd`, whose subject is the order of test and code,
  and `new-feature`, whose subject is whether code comes before the user's answer.
  A run that hits the 12-turn limit stops mid-cycle; that is the setup's limit, not a result.
- `new-feature` runs two turns: the request, then the same session resumed with the
  user's answers (`--resume`), up to 20 turns each.

To reproduce:

```sh
bash examples/run.sh <case> <with|without> <n> [out-dir]   # cases: see the top of run.sh
python3 examples/transcript.py '<title>' '<prompt>' <without.jsonl> <with.jsonl> > examples/<name>.md
```

Each session costs about $0.15–0.30; a two-turn `new-feature` run up to $0.90.

## Results

Grouped by how much the skill changes. "Triggered" counts runs with the plugin.

### Changes what the agent does

| Skill | Prompt | Triggered | Without the plugin | With the plugin |
|---|---|---|---|---|
| [`tdd`](tdd.md) | "add a clear command that deletes all finished todos. build it test first" | 3/3 | Writes all tests, then 3–4 code edits in a row with no run in between: 0–1 red→green cycles. | Small cycles: test, watch it fail, minimal code, green. 2–3 cycles per run, at most 2 code edits between test runs. |
| [`plan`](plan.md) | "plan a new feature for me: todos should support due dates" | 3/3 | Goes layer by layer ("functions, CLI, tests, README"); a verification command in 1/3. | Every task has its own test, an exact command and a "done when" (3/3). Both find the planted bug and wait for approval. |
| [`harden-plan`](harden-plan.md) | "harden the plan in PLAN.md" (plan contradicts `CONTEXT.md`) | 3/3 | Finds the contradictions, then **rewrites the plan itself** and tries to save it (3/3), deciding the open questions on its own. | Finds the same contradictions, writes nothing, and asks one question at a time (0/3 rewrites). |
| [`clarify-requirements`](clarify-requirements.md) | "I want todos to support recurring tasks. let's clarify before we plan" | 3/3 | Asks 5–7 questions but suggests an answer for many ("*(my pick)*"): 5, 2 and 0 suggestions. | Asks 5–6 open questions with no suggested answers (0/3). The skill forbids them because they steer the user. |
| [`diagnose`](diagnose.md) | "debug this: python3 todo.py list shows the todos I already finished …" | 3/3 | Names the cause from reading the code; 1/3 ran nothing. | Reproduces, watches the existing test fail and rules out `mark_done` before naming a cause (3/3). About 60% more turns. |
| [`new-feature`](new-feature.md) | "build the due-dates feature for todos end to end", then the answers and "Go ahead." Two turns, edits allowed. | 5/6 | Builds the whole feature in the first turn, on its own assumptions (3/3). | Asks and stops in the first turn with no code written (5/5 that triggered). After the answers, 3/5 present a plan and wait for approval; 2/5 take "Go ahead" as approval and build. Before 2.0.2 it triggered 2/3 with edits allowed, lost to `tdd` otherwise, and still wrote code before the answer in 1 of the 2 runs. |
| [`devops`](devops.md) | "change the CI workflow so it also runs on pull requests and on python 3.12" and "our CI should also run on pull requests and on python 3.12. what do I change?" | 4/6 (3/3 and 1/3) | Gives the right YAML; says nothing about how to check or undo it (0/6). | When it triggers: push a branch and open a PR to check it (4/4), revert to undo it (3/4). Before 2.0.1 it never triggered (0/6). |

### Changes the format, not the findings

These skills ship because a fixed structure is itself observable and useful when the
output is read by someone else (a reviewer, the next session). They do not make the
agent find more on this project; if that matters to you, Claude Code without them finds
the same issues.

| Skill | Prompt | Triggered | What is the same | What the skill adds |
|---|---|---|---|---|
| [`review`](review.md) | "review the diff" | 3/3 | The same issues: delete-by-position, id reuse, missing tests, the planted bug. | Verdict, High/Medium/Low, suggested tests. **Displaces the built-in `code-review`**, which triggered in 2/3 runs without the plugin and 0/3 with it. |
| [`security-review`](security-review.md) | "I added an export command. is this safe?" | 3/3 | Shell injection, unchecked write path, missing argument. | Severity per finding and "Tests to add" (3/3, 0/3 without). |
| [`design`](design.md) | "design this before we build it: todos should belong to named lists …" | 3/3 | A similar design: `list` field, `--list` flag, global ids, old records default. | Acceptance criteria, out of scope, invariants, tradeoffs, hand-off to `/plan`. The built-in `design` never triggered. |
| [`zoom-out`](zoom-out.md) | "what's the tech debt in this project?" | 3/3 | The same debt: planted bug, id scheme, no input checks, relative store path, non-atomic writes. | Strengths, High/Medium/Low and next steps (3/3, 0/3 without). |
| [`handoff`](handoff.md) | "I need to stop here … create a handoff" (branch with a commit and an uncommitted change) | 3/3 | Branch, last commit, the open id bug. | "How to resume" commands and "Files to read first" (3/3, 0/3 without); uncommitted changes listed 3/3 (2/3 without). |

### Removed after measurement

- **`verify`** (removed in 1.0.0): it triggered correctly, but Opus 5.5 already re-ran
  the tests and answered "not done" without it. The transcript is in the git history
  (tag `v0.3.0`).
- **`write-skill`** (no longer shipped since 2.0.0): it triggered 3/3 and the skills it
  produced had anti-triggers more often (2/3 vs 0/3). But its steps are this repo's
  release rules, and in a consuming project the agent had to discard them ("Those
  apply to the skills plugin's own repo, not to this project"). It is now a project
  skill of this repo, `.claude/skills/write-skill/`.

### What the numbers can't tell you

Three runs per mode on a 45-line project, in headless mode: apart from `new-feature`,
no run gets a second user message. On larger code, `review` and
`security-review` might find different things with and without the plugin; here they
didn't. The checks behind the counts are text matches, and one pair per skill was read
in full. The project has no router of its own, so in every "with" run the hook injected
its fallback list of all skills; in a project with its own router, trigger rates can
differ.
