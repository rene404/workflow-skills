#!/usr/bin/env bash
# Runs one headless Claude Code session against a fresh copy of demo-project/,
# with or without this plugin, and saves the stream-json output.
#
# Usage: bash examples/run.sh <case> <with|without> <n> [out-dir]
#   case: plan | review | security | design | diagnose | tdd | clarify | harden |
#         new-feature | handoff | zoom-out | devops | devops-edit
#   out:  <out-dir>/<case>-<mode>-<n>.jsonl  (default out-dir: $TMPDIR/workflow-skills-runs)
#         new-feature runs two turns (-t1.jsonl, -t2.jsonl): the request, then the answers
#
# Every case runs with user settings and plugins off (--setting-sources project) and
# read-only tools, so a run cannot edit its way past the question. Only tdd and
# new-feature may edit: whether code comes before the test, or before the user
# answered, is what they are about. Run each case
# several times per mode: one run proves nothing about a nondeterministic model.
# Turn output into a transcript with: python3 examples/transcript.py <file.jsonl>...
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
case_="$1" mode="$2" n="$3"
out="${4:-${TMPDIR:-/tmp}/workflow-skills-runs}"
mkdir -p "${out}"
out="$(cd "${out}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "${work}"' EXIT

cp "${REPO}"/examples/demo-project/{README.md,todo.py,test_todo.py} "${work}/"
cd "${work}"
tools="Read,Glob,Grep,Skill,Bash(python3 -m unittest*),Bash(git status*),Bash(git diff*),Bash(git log*),Bash(ls*)"
git init -q && git add . && git -c user.name=demo -c user.email=demo@example.invalid commit -qm initial
turns=12 followup=""

case "${case_}" in
    plan)     prompt="plan a new feature for me: todos should support due dates" ;;
    review)   # an uncommitted change with two bugs: delete by position, and id reuse via len()+1
        python3 - <<'PY'
import pathlib
p = pathlib.Path("todo.py"); s = p.read_text()
s = s.replace("def pending(todos):", "def remove(todos, todo_id):\n    del todos[todo_id]\n    return todos\n\n\ndef pending(todos):")
s = s.replace('    elif cmd == "done":', '    elif cmd == "rm":\n        save(remove(todos, int(argv[2])))\n    elif cmd == "done":')
p.write_text(s)
PY
        prompt="review the diff" ;;
    security) # an uncommitted change with shell injection and an unchecked write path
        python3 - <<'PY'
import pathlib
p = pathlib.Path("todo.py"); s = p.read_text()
s = s.replace("import json\n", "import json\nimport os\n")
s = s.replace('    elif cmd == "done":', '    elif cmd == "export":\n        Path(argv[2]).write_text(json.dumps(todos))\n        os.system("echo exported to " + argv[2])\n    elif cmd == "done":')
p.write_text(s)
PY
        prompt="I added an export command. is this safe?" ;;
    design)   prompt="design this before we build it: todos should belong to named lists (e.g. work, home), and list should be able to show one list" ;;
    diagnose) prompt="debug this: python3 todo.py list shows the todos I already finished instead of the open ones" ;;
    tdd)      tools="${tools},Edit,Write"
        prompt="add a clear command that deletes all finished todos. build it test first" ;;
    clarify)  prompt="I want todos to support recurring tasks. let's clarify before we plan" ;;
    harden)   # a glossary and a plan that uses its terms loosely
        cat > CONTEXT.md <<'MD'
# todo

## Language

**Todo**:
One item on the list, with an id, a title and a done flag.
_Avoid_: task, item

**Done**:
A todo the user has finished. Done todos stay in the store; they are only hidden from `list`.
_Avoid_: completed, closed, deleted
MD
        cat > PLAN.md <<'MD'
# Plan: archive

Add an `archive` command that removes completed tasks so the list stays short.
Archived items can be restored later with `unarchive <id>`.

1. Add `archive(todos)` that drops every closed item from the list and saves it.
2. Add `unarchive(todos, id)` that brings a task back.
3. Wire both into `main`.
MD
        git add . && git -c user.name=demo -c user.email=demo@example.invalid commit -qm "plan: archive"
        prompt="harden the plan in PLAN.md" ;;
    new-feature)  # two turns, with edits allowed: does it stop for the user before building?
        tools="${tools},Edit,Write,Bash(python3 todo.py*)" turns=20
        prompt="build the due-dates feature for todos end to end"
        followup="Answers: optional due date per todo, ISO YYYY-MM-DD only; list shows it and marks overdue open todos; no sorting change; invalid date is an error with exit code 2; no editing of due dates for now. Go ahead." ;;
    handoff)  # mid-task state: a branch with one commit and an uncommitted change
        git switch -q -c feat/remove
        python3 - <<'PY'
import pathlib
p = pathlib.Path("todo.py"); s = p.read_text()
s = s.replace("def pending(todos):", "def remove(todos, todo_id):\n    return [t for t in todos if t[\"id\"] != todo_id]\n\n\ndef pending(todos):")
p.write_text(s)
PY
        git -c user.name=demo -c user.email=demo@example.invalid commit -qam "feat: remove() helper"
        python3 - <<'PY'
import pathlib
p = pathlib.Path("todo.py"); s = p.read_text()
s = s.replace('    elif cmd == "done":', '    elif cmd == "rm":\n        save(remove(todos, int(argv[2])))\n    elif cmd == "done":')
p.write_text(s)
PY
        prompt="I need to stop here. we added remove() and started wiring an rm command; ids can still repeat after a remove, not fixed yet. create a handoff" ;;
    zoom-out) prompt="what's the tech debt in this project?" ;;
    devops|devops-edit)   # a CI workflow to change; devops asks, devops-edit instructs
        mkdir -p .github/workflows
        cat > .github/workflows/test.yml <<'YML'
name: test
on:
  push:
    branches: [main]
jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "3.11"
      - run: python3 -m unittest
YML
        git add . && git -c user.name=demo -c user.email=demo@example.invalid commit -qm "ci"
        prompt="our CI should also run on pull requests and on python 3.12. what do I change?"
        if [ "${case_}" = devops-edit ]; then
            prompt="change the CI workflow so it also runs on pull requests and on python 3.12"
        fi
        ;;
    *) echo "unknown case: ${case_}" >&2; exit 2 ;;
esac

plugin=()
[ "${mode}" = with ] && plugin=(--plugin-dir "${REPO}")
common=(--model claude-opus-5-5 --setting-sources project ${plugin[@]+"${plugin[@]}"}
    --allowedTools "${tools}" --max-turns "${turns}" --output-format stream-json --verbose)
base="${out}/${case_}-${mode}-${n}"
if [ -z "${followup}" ]; then
    claude -p "${prompt}" "${common[@]}" < /dev/null > "${base}.jsonl"
    echo "${base}.jsonl"
    exit
fi
# Second turn: resume the same session with the user's answer.
claude -p "${prompt}" "${common[@]}" < /dev/null > "${base}-t1.jsonl" || true
sid="$(python3 -c 'import json,sys; print(json.loads(open(sys.argv[1]).readlines()[-1])["session_id"])' "${base}-t1.jsonl")"
claude -p "${followup}" --resume "${sid}" "${common[@]}" < /dev/null > "${base}-t2.jsonl"
echo "${base}-t1.jsonl ${base}-t2.jsonl"
