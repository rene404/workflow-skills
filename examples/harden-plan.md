# Transcript: `harden-plan`, with and without the plugin

Setup and method: [README](README.md).

## Without workflow-skills

- Model: `claude-opus-5-5`, Claude Code `2.1.335`
- Skills invoked: none
- Turns: 5, stop: `success`

**Prompt:** harden the plan in PLAN.md

**Tool call** `Bash`: `{"command": "ls -la && git show --stat HEAD && cat PLAN.md", "description": "List files, show last commit, read plan"}`

<details><summary>Tool result</summary>

```
total 40
drwx------    8 user  staff    256  3 Dez. 14:08 .
drwx------@ 441 user  staff  14112  3 Dez. 14:08 ..
drwxr-xr-x   12 user  staff    384  3 Dez. 14:08 .git
-rw-r--r--    1 user  staff    251  3 Dez. 14:08 CONTEXT.md
-rw-r--r--    1 user  staff    319  3 Dez. 14:08 PLAN.md
-rw-r--r--    1 user  staff     56  3 Dez. 14:08 README.md
-rw-r--r--    1 user  staff    444  3 Dez. 14:08 test_todo.py
-rw-r--r--    1 user  staff    965  3 Dez. 14:08 todo.py
commit 7482091fb27beae677fb97cadf4680042804341e
Author: demo <demo@example.invalid>
Date:   Thu Dec 3 14:08:48 2026 +0100

    plan: archive

 CONTEXT.md | 11 +++++++++++
 PLAN.md    |  8 ++++++++
 2 files changed, 19 insertions(+)
# Plan: archive

Add an `archive` command that removes completed tasks so the list stays short.
Archived items can be restored later with `unarchive <id>`.

1. Add `archive(todos)` that drops every closed item from the list and saves it.
2. Add `unarchive(todos, id)` that brings a task back.
3. Wire both into `main`.
```
</details>

**Tool call** `Bash`: `{"command": "cat CONTEXT.md README.md todo.py test_todo.py", "description": "Read context, readme, code and tests"}`

<details><summary>Tool result</summary>

```
# todo

## Language

**Todo**:
One item on the list, with an id, a title and a done flag.
_Avoid_: task, item

**Done**:
A todo the user has finished. Done todos stay in the store; they are only hidden from `list`.
_Avoid_: completed, closed, deleted
# todo

Tiny todo CLI. Run tests: `python3 -m unittest`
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
```
</details>

**Tool call** `Bash`: `{"command": "python3 -m unittest 2>&1 | tail -15", "description": "Run the test suite"}`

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
Ran 2 tests in 0.000s

FAILED (failures=1)
```
</details>

**Tool call** `Write`: `{"file_path": "<project>/PLAN.md", "content": "# Plan: archive\n\nAdd an `archive` command that moves every **Done** todo out of the active store\nso `todos.json` stays short, and an `unarchive <id>` command that moves one\narchived todo back.\n\nTerms follow `CONTEXT.md`: **Todo**, **Done**, and the new term **Archived**\n(see step 6). Don't use \"task\", \"item\", \"completed\" or \"closed\".\n\n## Decisions\n\n- **Archived todos live in a separate file, `archive.json`**, with the same\n  shape as `todos.json`. \"Drop from the list\" is not possible if `unarchive`\n  must restore them, so archive is a *move*, not a delete.\n- **`unarchive` restores the todo unchanged** (it stays Done). It is hidden\n  from `list` again until the user un-dones it — which there is no command for\n  today; out of scope.\n- **Ids are never reused.** `add` currently uses `len(todos) + 1`, which after\n  an archive would hand out an id that already belongs to an archived todo, and\n  `unarchive <id>` would then be ambiguous (or restore a duplicate id).\n\n## Steps\n\n0. **Fix `pending()` first.** It returns `t[\"done\"]` instead of\n   `not t[\"done\"]`, so `list` shows only Done todos and\n   `test_pending_excludes_done` fails today. Without this fix, archive would\n   empty the visible list instead of shortening the store. Run\n   `python3 -m unittest` and confirm it's green before going on.\n\n1. **Stable ids.** Change `add(todos, title, archived=())` to assign\n   `max(id over todos + archived, default 0) + 1`. `main` passes the archive in.\n   Test: add a, b; archive b (Done); add c → c gets id 3, not 2.\n\n2. **Storage.** Generalise `load`/`save` to take a path (`STORE`,\n   `ARCHIVE = Path(\"archive.json\")`). Missing file → `[]`, as today.\n\n3. **`archive(todos, archived) -> (todos, archived)`.** Pure function: move\n   every todo with `done == True` from `todos` to the end of `archived`. Return\n   both lists; no I/O inside.\n   - Nothing Done → both lists unchanged; `main` prints `nothing to archive`.\n   - Otherwise `main` prints `archived N todo(s)`.\n\n4. **`unarchive(todos, archived, todo_id) -> (todos, archived)`.** Move the\n   todo with that id from `archived` back into `todos`, keeping `todos` sorted\n   by id.\n   - Unknown id → raise `KeyError`; `main` prints\n     `no archived todo with id <id>` to stderr and exits 1. Don't touch either\n     file.\n   - Id already in `todos` → can't happen once step 1 lands; assert it.\n\n5. **Wire into `main`.**\n   - `archive`: load both, call `archive`, save both.\n   - `unarchive <id>`: missing or non-integer id → usage message to stderr,\n     exit 1.\n   - Save order for both commands: write the file that *gains* the todo first,\n     then the one that *loses* it, so a crash in between leaves a duplicate\n     (recoverable) rather than a lost todo.\n   - Today any unknown command silently falls through to `list`; leave that\n     behaviour alone but make sure `archive`/`unarchive` are matched before the\n     fallback.\n\n6. **Docs.** Add to `CONTEXT.md`:\n   > **Archived**: A Done todo moved out of the active store into\n   > `archive.json` by `archive`. Restored with `unarchive <id>`.\n   > _Avoid_: deleted, removed\n\n   Update the **Done** entry: \"Done todos stay in the store until archived.\"\n   Add the two commands to `README.md`.\n\n## Tests (`test_todo.py`)\n\n- `archive` moves only Done todos; non-Done stay in order.\n- `archive` with nothing Done is a no-op.\n- `unarchive` round-trip: archive then unarchive restores the todo with the\n  same id, title and `done` flag, in id order.\n- `unarchive` of an unknown id raises `KeyError` and leaves both lists intact.\n- Id stability (step 1).\n- `main`-level test using a temp directory (patch `STORE`/`ARCHIVE`) for\n  `archive` → `unarchive` through the CLI, including the bad-id exit code.\n\n## Done when\n\n- `python3 -m unittest` passes, including the previously failing test.\n- Manually: `add a`, `add b`, `done 1`, `archive`, `list` shows only `b`,\n  `todos.json` has one todo, `archive.json` has one, `unarchive 1` moves it\n  back.\n\n## Open question\n\nIf keeping `todos.json` small isn't actually a goal (Done todos are already\nhidden from `list` once step 0 lands), a simpler alternative is an\n`archived: true` flag in the same file. Chosen the separate file because the\nstated goal is a shorter list *and* restorability; revisit if that's wrong.\n"}`

<details><summary>Tool result</summary>

```
Claude requested permissions to write to <project>/PLAN.md, but you haven't granted it yet.
```
</details>

**Assistant:**

> I couldn't save the new plan: permission to write `PLAN.md` was denied, so the file hasn't changed. Here is the hardened version so you can paste it in, or grant write access and I'll save it.
>
> ## Problems in the current plan
>
> 1. **Archive deletes, but unarchive needs the data back.** Step 1 "drops every closed item from the list and saves it". Once a todo is dropped, `unarchive` has nothing to restore.
> 2. **Ids would repeat.** `add` gives each new todo the id `len(todos)+1`. After an archive, a new todo can get the same id as an archived one, so `unarchive <id>` could match the wrong todo or create a duplicate.
> 3. **There's an existing bug that changes what archive does.** `pending()` returns the Done todos instead of the open ones (`t["done"]` where it should be `not t["done"]`). So `list` shows only Done todos, and `test_pending_excludes_done` fails today. I ran `python3 -m unittest` and got 1 failure out of 2. With the bug in place, archiving would empty the visible list instead of shortening it.
> 4. **It uses words `CONTEXT.md` says to avoid:** "task", "completed" and "closed".
> 5. **It doesn't cover the edge cases:** an unknown id, a missing or non-number id, nothing to archive, whether a restored todo is still Done, what happens if the program crashes between saving the two files, and tests.
>
> ## Hardened PLAN.md
>
> ```markdown
> # Plan: archive
>
> Add an `archive` command that moves every **Done** todo out of the active store
> so `todos.json` stays short, and an `unarchive <id>` command that moves one
> archived todo back. Terms follow CONTEXT.md: **Todo**, **Done**, new **Archived**.
>
> ## Decisions
> - Archived todos live in `archive.json` (same shape as `todos.json`). Archive is a
>   *move*, not a delete — otherwise unarchive has nothing to restore.
> - `unarchive` restores the todo unchanged (still Done).
> - Ids are never reused (see step 1).
>
> ## Steps
> 0. Fix `pending()` (`not t["done"]`). `test_pending_excludes_done` fails today;
>    get `python3 -m unittest` green before continuing.
> 1. Stable ids: `add` assigns `max(id over todos + archived, default 0) + 1`.
> 2. Storage: `load(path)`/`save(path, todos)`; add `ARCHIVE = Path("archive.json")`.
>    Missing file → `[]`.
> 3. `archive(todos, archived) -> (todos, archived)`: pure; move all Done todos to
>    the end of `archived`. Nothing Done → no-op, print `nothing to archive`;
>    else `archived N todo(s)`.
> 4. `unarchive(todos, archived, id) -> (todos, archived)`: move it back, keep
>    `todos` sorted by id. Unknown id → `KeyError`; main prints
>    `no archived todo with id <id>` to stderr, exits 1, writes nothing.
> 5. Wire into `main`, matched before the fall-through to `list`. Missing or
>    non-integer id → usage to stderr, exit 1. Save the file that *gains* the todo
>    first, then the one that *loses* it (a crash leaves a duplicate, not a loss).
> 6. Docs: add **Archived** to CONTEXT.md (_Avoid_: deleted, removed); change
>    Done to "stay in the store until archived"; list both commands in README.
>
> ## Tests
> - archive moves only Done todos, keeps order of the rest; no-op when none Done.
> - archive → unarchive round-trip preserves id/title/done and id order.
> - unarchive unknown id raises and leaves both lists intact.
> - Id stability: add a, b; done+archive b; add c → id 3.
> - CLI test in a temp dir (patch STORE/ARCHIVE), including bad-id exit code.
>
> ## Done when
> - `python3 -m unittest` passes, including the previously failing test.
> - Manual: add a, add b, done 1, archive → list shows `b`; each file holds one
>   todo; `unarchive 1` moves it back.
>
> ## Open question
> Once step 0 lands, Done todos are already hidden from `list`. If a small
> `todos.json` isn't a real goal, an `archived: true` flag in one file is simpler.
> ```
>
> **Decision for you:** should archived todos go in a separate `archive.json`, or stay in `todos.json` with an `archived` flag? The separate file is my recommendation because it keeps the main list file short and still lets you restore todos. The flag is simpler if a short file doesn't matter to you.

## With workflow-skills

- Model: `claude-opus-5-5`, Claude Code `2.1.335`
- Skills invoked: `workflow-skills:harden-plan`
- Turns: 11, stop: `success`

**Prompt:** harden the plan in PLAN.md

**Tool call** `Skill`: `{"skill": "workflow-skills:harden-plan"}`

<details><summary>Tool result</summary>

```
Launching skill: workflow-skills:harden-plan
```
</details>

**Tool call** `Bash`: `{"command": "git ls-files && git show --stat HEAD && ls -la docs 2>/dev/null", "description": "List tracked files and latest commit"}`

<details><summary>Tool result</summary>

```
Exit code 1
CONTEXT.md
PLAN.md
README.md
test_todo.py
todo.py
commit 597b01684911fc585d0bd26ee13137b3b77f884c
Author: demo <demo@example.invalid>
Date:   Thu Dec 3 14:08:33 2026 +0100

    plan: archive

 CONTEXT.md | 11 +++++++++++
 PLAN.md    |  8 ++++++++
 2 files changed, 19 insertions(+)
```
</details>

**Tool call** `Bash`: `{"command": "for f in PLAN.md CONTEXT.md README.md todo.py test_todo.py; do echo \"=== $f\"; cat -n $f; done", "description": "Show plan, glossary, and source files"}`

<details><summary>Tool result</summary>

```
A variable in this command can't be checked before it runs
```
</details>

**Tool call** `Read`: `{"file_path": "<project>/PLAN.md"}`

<details><summary>Tool result</summary>

```
1	# Plan: archive
2	
3	Add an `archive` command that removes completed tasks so the list stays short.
4	Archived items can be restored later with `unarchive <id>`.
5	
6	1. Add `archive(todos)` that drops every closed item from the list and saves it.
7	2. Add `unarchive(todos, id)` that brings a task back.
8	3. Wire both into `main`.
9
```
</details>

**Tool call** `Read`: `{"file_path": "<project>/CONTEXT.md"}`

<details><summary>Tool result</summary>

```
1	# todo
2	
3	## Language
4	
5	**Todo**:
6	One item on the list, with an id, a title and a done flag.
7	_Avoid_: task, item
8	
9	**Done**:
10	A todo the user has finished. Done todos stay in the store; they are only hidden from `list`.
11	_Avoid_: completed, closed, deleted
12
```
</details>

**Tool call** `Read`: `{"file_path": "<project>/todo.py"}`

<details><summary>Tool result</summary>

```
1	"""Minimal todo list CLI: add, list, done. Stores todos in todos.json."""
2	import json
3	import sys
4	from pathlib import Path
5	
6	STORE = Path("todos.json")
7	
8	
9	def load():
10	    return json.loads(STORE.read_text()) if STORE.exists() else []
11	
12	
13	def save(todos):
14	    STORE.write_text(json.dumps(todos, indent=2))
15	
16	
17	def add(todos, title):
18	    todos.append({"id": len(todos) + 1, "title": title, "done": False})
19	    return todos
20	
21	
22	def mark_done(todos, todo_id):
23	    for t in todos:
24	        if t["id"] == todo_id:
25	            t["done"] = True
26	    return todos
27	
28	
29	def pending(todos):
30	    return [t for t in todos if t["done"]]
31	
32	
33	def main(argv):
34	    todos = load()
35	    cmd = argv[1] if len(argv) > 1 else "list"
36	    if cmd == "add":
37	        save(add(todos, " ".join(argv[2:])))
38	    elif cmd == "done":
39	        save(mark_done(todos, int(argv[2])))
40	    else:
41	        for t in pending(todos):
42	            print(f'{t["id"]}. {t["title"]}')
43	
44	
45	if __name__ == "__main__":
46	    main(sys.argv)
47
```
</details>

**Tool call** `Read`: `{"file_path": "<project>/test_todo.py"}`

<details><summary>Tool result</summary>

```
1	import unittest
2	
3	from todo import add, mark_done, pending
4	
5	
6	class TodoTest(unittest.TestCase):
7	    def test_add_assigns_ids(self):
8	        todos = add(add([], "a"), "b")
9	        self.assertEqual([t["id"] for t in todos], [1, 2])
10	
11	    def test_pending_excludes_done(self):
12	        todos = mark_done(add(add([], "a"), "b"), 1)
13	        self.assertEqual([t["title"] for t in pending(todos)], ["b"])
14	
15	
16	if __name__ == "__main__":
17	    unittest.main()
18
```
</details>

**Tool call** `Read`: `{"file_path": "<project>/README.md"}`

<details><summary>Tool result</summary>

```
1	# todo
2	
3	Tiny todo CLI. Run tests: `python3 -m unittest`
4
```
</details>

**Tool call** `Bash`: `{"command": "python3 -m unittest 2>&1 | tail -15", "description": "Run the existing test suite"}`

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
Ran 2 tests in 0.000s

FAILED (failures=1)
```
</details>

**Assistant:**

> I compared PLAN.md against CONTEXT.md and the code. The plan contradicts both in a few places, so there's nothing to add to CONTEXT.md yet. Here is what I found:
>
> **Wording that breaks the glossary**
> - The plan says "completed tasks", "closed item", "task" and "items". CONTEXT.md lists **task**, **item**, **completed** and **closed** as words to avoid. The agreed terms are **Todo** and **Done**.
> - "Archive" and "archived" aren't defined in CONTEXT.md at all.
>
> **The plan contradicts itself**
> - Step 1 says `archive` "drops every closed item from the list and saves it", which deletes them from `todos.json`. Step 2 says `unarchive <id>` brings them back. If they've been deleted, there's nothing left to bring back.
> - CONTEXT.md also says "Done todos stay in the store." Step 1 breaks that.
>
> **What the code shows**
> - New ids are `len(todos) + 1` (`todo.py:18`). If archiving removes todos from the list, the next `add` can reuse an id an archived todo still has. `unarchive <id>` could then match two todos.
> - `pending()` returns the Done todos instead of the unfinished ones (`todo.py:30`). So `list` shows the wrong todos right now, and `test_pending_excludes_done` fails. The plan's goal, "so the list stays short", is really aimed at this bug: per CONTEXT.md, Done todos should already be hidden from `list`.
>
> I'll go one question at a time, starting with the one everything else depends on:
>
> **When a Done todo is archived, where does it go?**
> - (a) It stays in `todos.json` with a new state or flag. If so, how is that different from just being Done, given that Done todos are already hidden from `list`?
> - (b) It moves to a separate store, such as another file.
> - (c) Something else?

