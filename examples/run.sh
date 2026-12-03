#!/usr/bin/env bash
# Runs one headless Claude Code session against a fresh copy of demo-project/,
# with or without this plugin, and saves the stream-json output.
#
# Usage: bash examples/run.sh <case> <with|without> <n> [out-dir]
#   case: plan | review | security | design | diagnose
#   out:  <out-dir>/<case>-<mode>-<n>.jsonl  (default out-dir: $TMPDIR/workflow-skills-runs)
#
# Every case runs with user settings and plugins off (--setting-sources project) and
# read-only tools, so a run cannot edit its way past the question. Run each case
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
git init -q && git add . && git -c user.name=demo -c user.email=demo@example.invalid commit -qm initial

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
    *) echo "unknown case: ${case_}" >&2; exit 2 ;;
esac

plugin=()
[ "${mode}" = with ] && plugin=(--plugin-dir "${REPO}")
claude -p "${prompt}" --model claude-opus-5-5 --setting-sources project ${plugin[@]+"${plugin[@]}"} \
    --allowedTools "Read,Glob,Grep,Skill,Bash(python3 -m unittest*),Bash(git status*),Bash(git diff*),Bash(git log*),Bash(ls*)" \
    --max-turns 12 --output-format stream-json --verbose \
    < /dev/null > "${out}/${case_}-${mode}-${n}.jsonl"
echo "${out}/${case_}-${mode}-${n}.jsonl"
