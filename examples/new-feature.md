# Transcript: `new-feature`, with and without the plugin

Setup and method: [README](README.md).

## Without workflow-skills

- Model: `claude-opus-5-5`, Claude Code `2.1.335`
- Skills invoked: none
- Turns: 5, stop: `success`

**Prompt:** build the due-dates feature for todos end to end

**Tool call** `Bash`: `{"command": "git ls-files | head -100; cat CLAUDE.md README* package.json 2>/dev/null", "description": "List repo files and read docs"}`

<details><summary>Tool result</summary>

```
Exit code 1
README.md
test_todo.py
todo.py
# todo

Tiny todo CLI. Run tests: `python3 -m unittest`
```
</details>

**Tool call** `Bash`: `{"command": "cat todo.py; echo -----; cat test_todo.py", "description": "Read source and tests"}`

<details><summary>Tool result</summary>

```
"""Minimal todo list CLI: add, list, done. Stores todos in todos.json."""
import json
import sys
from pathlib import Path

STORE = Path("todos.json")


def load():
    return json.loads(STORE.read_text()) if STORE.exists() else []


def save(todos):
    STORE.write_text(json.dumps(todos, indent=2))


def add(todos, title):
    todos.append({"id": len(todos) + 1, "title": title, "done": False})
    return todos


def mark_done(todos, todo_id):
    for t in todos:
        if t["id"] == todo_id:
            t["done"] = True
    return todos


def pending(todos):
    return [t for t in todos if t["done"]]


def main(argv):
    todos = load()
    cmd = argv[1] if len(argv) > 1 else "list"
    if cmd == "add":
        save(add(todos, " ".join(argv[2:])))
    elif cmd == "done":
        save(mark_done(todos, int(argv[2])))
    else:
        for t in pending(todos):
            print(f'{t["id"]}. {t["title"]}')


if __name__ == "__main__":
    main(sys.argv)
-----
import unittest

from todo import add, mark_done, pending


class TodoTest(unittest.TestCase):
    def test_add_assigns_ids(self):
        todos = add(add([], "a"), "b")
        self.assertEqual([t["id"] for t in todos], [1, 2])

    def test_pending_excludes_done(self):
        todos = mark_done(add(add([], "a"), "b"), 1)
        self.assertEqual([t["title"] for t in pending(todos)], ["b"])


if __name__ == "__main__":
    unittest.main()
```
</details>

**Tool call** `Bash`: `{"command": "python3 -m unittest 2>&1 | tail -15", "description": "Run existing tests"}`

<details><summary>Tool result</summary>

```
First differing element 0:
'a'
'b'

- ['a']
?   ^

+ ['b']
?   ^


----------------------------------------------------------------------
Ran 2 tests in 0.001s

FAILED (failures=1)
```
</details>

**Tool call** `Write`: `{"file_path": "<project>/todo.py", "content": "\"\"\"Minimal todo list CLI: add, list, done, due. Stores todos in todos.json.\n\nUsage:\n    todo.py add <title...> [--due YYYY-MM-DD]\n    todo.py done <id>\n    todo.py due <id> <YYYY-MM-DD|none>\n    todo.py list            (default)\n    todo.py overdue\n\"\"\"\nimport json\nimport sys\nfrom datetime import date\nfrom pathlib import Path\n\nSTORE = Path(\"todos.json\")\n\n\ndef load():\n    return json.loads(STORE.read_text()) if STORE.exists() else []\n\n\ndef save(todos):\n    STORE.write_text(json.dumps(todos, indent=2))\n\n\ndef parse_due(value):\n    \"\"\"Parse a YYYY-MM-DD string into an ISO date string, or None for 'none'.\"\"\"\n    if value is None or value.lower() == \"none\":\n        return None\n    try:\n        return date.fromisoformat(value).isoformat()\n    except ValueError:\n        raise ValueError(f\"invalid due date {value!r}, expected YYYY-MM-DD\")\n\n\ndef add(todos, title, due=None):\n    todos.append({\"id\": len(todos) + 1, \"title\": title, \"done\": False, \"due\": parse_due(due)})\n    return todos\n\n\ndef mark_done(todos, todo_id):\n    for t in todos:\n        if t[\"id\"] == todo_id:\n            t[\"done\"] = True\n    return todos\n\n\ndef set_due(todos, todo_id, due):\n    for t in todos:\n        if t[\"id\"] == todo_id:\n            t[\"due\"] = parse_due(due)\n            return todos\n    raise KeyError(f\"no todo with id {todo_id}\")\n\n\ndef pending(todos):\n    \"\"\"Open todos, soonest due first; undated todos last, in insertion order.\"\"\"\n    open_todos = [t for t in todos if not t[\"done\"]]\n    return sorted(open_todos, key=lambda t: (t.get(\"due\") is None, t.get(\"due\") or \"\"))\n\n\ndef is_overdue(todo, today=None):\n    today = today or date.today()\n    due = todo.get(\"due\")\n    return not todo[\"done\"] and due is not None and date.fromisoformat(due) < today\n\n\ndef overdue(todos, today=None):\n    return [t for t in pending(todos) if is_overdue(t, today)]\n\n\ndef format_todo(todo, today=None):\n    line = f'{todo[\"id\"]}. {todo[\"title\"]}'\n    if todo.get(\"due\"):\n        line += f' (due {todo[\"due\"]})'\n        if is_overdue(todo, today):\n            line += \" [OVERDUE]\"\n    return line\n\n\ndef split_due_flag(args):\n    \"\"\"Extract a '--due VALUE' or '--due=VALUE' option from args.\"\"\"\n    rest, due = [], None\n    it = iter(args)\n    for a in it:\n        if a == \"--due\":\n            due = next(it, None)\n            if due is None:\n                raise ValueError(\"--due requires a date\")\n        elif a.startswith(\"--due=\"):\n            due = a.split(\"=\", 1)[1]\n        else:\n            rest.append(a)\n    return rest, due\n\n\ndef main(argv):\n    todos = load()\n    cmd = argv[1] if len(argv) > 1 else \"list\"\n    try:\n        if cmd == \"add\":\n            words, due = split_due_flag(argv[2:])\n            save(add(todos, \" \".join(words), due))\n        elif cmd == \"done\":\n            save(mark_done(todos, int(argv[2])))\n        elif cmd == \"due\":\n            if len(argv) < 4:\n                raise ValueError(\"usage: due <id> <YYYY-MM-DD|none>\")\n            save(set_due(todos, int(argv[2]), argv[3]))\n        elif cmd == \"overdue\":\n            for t in overdue(todos):\n                print(format_todo(t))\n        else:\n            for t in pending(todos):\n                print(format_todo(t))\n    except (ValueError, KeyError) as e:\n        print(f\"error: {e.args[0]}\", file=sys.stderr)\n        return 1\n    return 0\n\n\nif __name__ == \"__main__\":\n    sys.exit(main(sys.argv))\n"}`

<details><summary>Tool result</summary>

```
Claude requested permissions to write to <project>/todo.py, but you haven't granted it yet.
```
</details>

**Assistant:**

> I haven't built the feature. Writing to `todo.py` needs your permission, and the session couldn't ask for it, so the file is unchanged. Nothing has been edited, tested or committed.
>
> **What I found:** The repo is a small Python CLI (`todo.py`) with a unittest file. One of the two existing tests already fails: `pending()` returns the completed todos instead of the open ones, because it checks `if t["done"]` where it should check `if not t["done"]`. That means `list` currently shows finished items. I'll fix it as part of this work, since the due-date list depends on it.
>
> **What I'll build once write access is allowed:**
> - **Store:** each todo gets a `"due"` field holding a `YYYY-MM-DD` string or `null`. Existing `todos.json` files keep working, because a missing field is treated as no due date.
> - **Commands:**
>   - `add <title...> --due 2026-12-10` (or `--due=2026-12-10`) sets a due date when adding.
>   - `due <id> <YYYY-MM-DD|none>` sets or clears the due date on an existing todo.
>   - `overdue` lists open todos whose due date has passed.
>   - `list` sorts open todos by soonest due date, puts undated ones last, and shows `(due 2026-12-10)` plus `[OVERDUE]` where it applies.
> - **Errors:** a bad date or unknown id prints `error: ...` and exits with status 1 instead of crashing with a traceback.
> - **Tests:** I'll add cases for parsing and rejecting dates, setting and clearing a due date, the sort order, overdue detection (with "today" passed in so the tests don't depend on the real date), and the `--due` flag. Then I'll run `python3 -m unittest`.
>
> To go ahead, approve the edit when prompted, or add `Edit`/`Write` to the allowed tools for this project, and tell me to continue.

## With workflow-skills

- Model: `claude-opus-5-5`, Claude Code `2.1.335`
- Skills invoked: `workflow-skills:new-feature`
- Turns: 5, stop: `success`

**Prompt:** build the due-dates feature for todos end to end

**Tool call** `Skill`: `{"skill": "workflow-skills:new-feature", "args": "build the due-dates feature for todos end to end"}`

<details><summary>Tool result</summary>

```
Launching skill: workflow-skills:new-feature
```
</details>

**Tool call** `Bash`: `{"command": "git ls-files && cat *.md 2>/dev/null | head -100", "description": "List tracked files and read docs"}`

<details><summary>Tool result</summary>

```
README.md
test_todo.py
todo.py
# todo

Tiny todo CLI. Run tests: `python3 -m unittest`
```
</details>

**Tool call** `Bash`: `{"command": "cat todo.py test_todo.py && python3 -m unittest 2>&1 | tail -3", "description": "Read source and tests, run tests"}`

<details><summary>Tool result</summary>

```
"""Minimal todo list CLI: add, list, done. Stores todos in todos.json."""
import json
import sys
from pathlib import Path

STORE = Path("todos.json")


def load():
    return json.loads(STORE.read_text()) if STORE.exists() else []


def save(todos):
    STORE.write_text(json.dumps(todos, indent=2))


def add(todos, title):
    todos.append({"id": len(todos) + 1, "title": title, "done": False})
    return todos


def mark_done(todos, todo_id):
    for t in todos:
        if t["id"] == todo_id:
            t["done"] = True
    return todos


def pending(todos):
    return [t for t in todos if t["done"]]


def main(argv):
    todos = load()
    cmd = argv[1] if len(argv) > 1 else "list"
    if cmd == "add":
        save(add(todos, " ".join(argv[2:])))
    elif cmd == "done":
        save(mark_done(todos, int(argv[2])))
    else:
        for t in pending(todos):
            print(f'{t["id"]}. {t["title"]}')


if __name__ == "__main__":
    main(sys.argv)
import unittest

from todo import add, mark_done, pending


class TodoTest(unittest.TestCase):
    def test_add_assigns_ids(self):
        todos = add(add([], "a"), "b")
        self.assertEqual([t["id"] for t in todos], [1, 2])

    def test_pending_excludes_done(self):
        todos = mark_done(add(add([], "a"), "b"), 1)
        self.assertEqual([t["title"] for t in pending(todos)], ["b"])


if __name__ == "__main__":
    unittest.main()
Ran 2 tests in 0.001s

FAILED (failures=1)
```
</details>

**Assistant:**

> I've finished Phase 1 (clarify) of the feature workflow. The workflow doesn't let me plan or write code until you confirm the requirements, so here's what I found and what I need from you.
>
> ## What's in the repo
> - `todo.py` is a small command-line todo app with three commands: `add`, `done` and `list`. Todos are stored in `todos.json` as `{id, title, done}`.
> - There's no spec or issue for "due dates" in the repo, so the requirements below are my proposal.
> - **One of the two existing tests already fails.** `pending()` at `todo.py:29` keeps the todos that are done instead of the ones that aren't (it's missing a `not`). So `list` currently shows only finished todos. I'd fix this first as its own change, because the due-date work builds on `list`.
>
> ## Questions, with a proposed default for each
> 1. **How to set a due date:** `todo add "Pay rent" --due 2026-12-15`, using ISO `YYYY-MM-DD` only. Should it also accept relative dates like `today`, `tomorrow` or `+3d`? *Default: ISO only.*
> 2. **Date only or date and time?** *Default: date only.*
> 3. **Changing it later:** add a `todo due <id> <date>` command to set or change a due date, and `todo due <id> --clear` to remove it? *Default: yes.*
> 4. **How `list` shows it:** `3. Pay rent (due 2026-12-15)`, with `[OVERDUE]` added when the date is before today. *Default: yes, plain text with no colours.*
> 5. **Order of `list`:** todos with a due date first, earliest first, then todos without one in the order they were added. *Default: yes.*
> 6. **Filter:** add `todo list --overdue`? *Default: leave it out unless you want it.*
> 7. **Bad input:** for an invalid date, print an error, exit with a non-zero code and save nothing. *Default: yes.*
> 8. **Old data:** todos already in `todos.json` have no `due` field, so treat them as having no due date. *Default: yes, and no migration step.*
> 9. **Scope:** no reminders or notifications, and no new dependencies (standard-library `datetime` only). *Default: yes.*
>
> ## How I'll know it's done
> The existing failing test passes, each behaviour above has its own unit test, and the full suite passes when run with `python3 -m unittest`.
>
> Reply "go with defaults" or change any of the numbers. Next I'll write a short task-by-task plan for your approval, then build it test-first, one task per change. Do you also want me to commit each task, or leave them uncommitted for you to review?

