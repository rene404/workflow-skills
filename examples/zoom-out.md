# Transcript: `zoom-out`, with and without the plugin

Setup and method: [README](README.md).

## Without workflow-skills

- Model: `claude-opus-5-5`, Claude Code `2.1.335`
- Skills invoked: none
- Turns: 4, stop: `success`

**Prompt:** what's the tech debt in this project?

**Tool call** `Bash`: `{"command": "git ls-files | head -200 && git ls-files | wc -l", "description": "List tracked files"}`

<details><summary>Tool result</summary>

```
README.md
test_todo.py
todo.py
       3
```
</details>

**Tool call** `Bash`: `{"command": "cat -n README.md todo.py test_todo.py", "description": "Show all project files"}`

<details><summary>Tool result</summary>

```
     1	# todo
     2	
     3	Tiny todo CLI. Run tests: `python3 -m unittest`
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
```
</details>

**Tool call** `Bash`: `{"command": "python3 -m unittest 2>&1 | tail -8", "description": "Run the test suite"}`

<details><summary>Tool result</summary>

```
+ ['b']
?   ^


----------------------------------------------------------------------
Ran 2 tests in 0.001s

FAILED (failures=1)
```
</details>

**Assistant:**

> This is a small project: three files and 46 lines in `todo.py`. One item is a real bug, and the test suite catches it. The rest is minor debt, roughly most important first.
>
> ### Bug (one test currently fails)
> - **`pending()` returns the wrong items** (`todo.py:30`). It keeps todos where `t["done"]` is true, so it returns finished items, not open ones. Running `python3 -m unittest` fails `test_pending_excludes_done`. Because of this, `todo list` only ever shows the items you've already finished. The fix is `if not t["done"]`.
>
> ### Robustness
> - **The ID scheme is fragile** (`todo.py:18`). `id = len(todos) + 1` works only because nothing can be deleted. As soon as you add a delete or clear command, IDs will repeat. Use `max(ids) + 1` instead, or store a counter.
> - **`mark_done` does nothing when the ID doesn't exist** (`todo.py:22-26`). `todo done 99` exits successfully without doing anything or giving any message.
> - **The CLI doesn't check its input** (`todo.py:36-39`):
>   - `todo done` with no ID crashes with an `IndexError`.
>   - `todo done abc` crashes with a `ValueError`.
>   - `todo add` with no title saves an empty todo.
>   - An unknown command like `todo dnoe 1` quietly falls through to `list`, so typos go unnoticed.
> - **Hardcoded relative storage path** (`todo.py:6`). `todos.json` is resolved against the current directory, so running the tool from a different folder gives you a different, empty list. It also means the store isn't configurable, and tests can't point it at a temp file.
> - **Writes aren't atomic and there's no error handling** (`todo.py:9-14`). If the program is interrupted mid-write, or the JSON is edited by hand and becomes invalid, it crashes with a traceback and the data may be lost.
>
> ### Design and maintainability
> - **Hand-rolled argument parsing.** `argparse` would give you help text, usage errors and input validation for free, which would remove most of the validation gaps above.
> - **Mixed mutation styles.** `add` and `mark_done` change the list in place and also return it. That works, but it's easy to misuse. Pick one style.
> - **No type hints, and todos are untyped dicts.** A `dataclass` or `TypedDict` would make the data's shape explicit.
>
> ### Tests and tooling
> - **Test coverage is thin.** There are two tests. Nothing covers `load`, `save`, `main`, error cases, or a missing or corrupt store file.
> - **No CI, linter, `pyproject.toml`, `.gitignore` (`todos.json` could be committed by accident), or packaging/entry point.** Also, the README covers only how to run the tests, not how to use the tool.
>
> If you want me to fix any of this, I'd start with the `pending()` bug, then add input validation and switch to `argparse`.

## With workflow-skills

- Model: `claude-opus-5-5`, Claude Code `2.1.335`
- Skills invoked: `workflow-skills:zoom-out`
- Turns: 9, stop: `success`

**Prompt:** what's the tech debt in this project?

**Tool call** `Skill`: `{"skill": "workflow-skills:zoom-out"}`

<details><summary>Tool result</summary>

```
Launching skill: workflow-skills:zoom-out
```
</details>

**Tool call** `Bash`: `{"command": "git ls-files | head -200 && git ls-files | wc -l && ls -la", "description": "List tracked files in repo"}`

<details><summary>Tool result</summary>

```
README.md
test_todo.py
todo.py
       3
total 24
drwx------    6 user  staff    192  3 Dez. 14:10 .
drwx------@ 441 user  staff  14112  3 Dez. 14:10 ..
drwxr-xr-x   12 user  staff    384  3 Dez. 14:10 .git
-rw-r--r--    1 user  staff     56  3 Dez. 14:10 README.md
-rw-r--r--    1 user  staff    444  3 Dez. 14:10 test_todo.py
-rw-r--r--    1 user  staff    965  3 Dez. 14:10 todo.py
```
</details>

**Tool call** `Bash`: `{"command": "for f in README.md todo.py test_todo.py; do echo \"=== $f\"; cat -n $f; done", "description": "Show contents of all three files"}`

<details><summary>Tool result</summary>

```
A variable in this command can't be checked before it runs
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

**Assistant:**

> The project is small: `todo.py` (47 lines), `test_todo.py` and a 3-line README. Before the debt, there's a live bug. I ran `python3 -m unittest` and 1 of the 2 tests fails.
>
> ## Architecture Health Review
>
> ### Strengths
> - The core functions (`add`, `mark_done`, `pending`) take a list and return a list, and are kept apart from file reading/writing and the command-line code. That makes them easy to test.
> - No dependencies outside Python's standard library, and the code is easy to follow.
>
> ### Findings
>
> #### High
> - **`pending()` returns the wrong items** (`todo.py:30`): it keeps todos where `t["done"]` is true, so it returns finished items instead of open ones. That breaks the default `list` command and is why `test_pending_excludes_done` fails. → Change it to `not t["done"]`. The failing test already covers it.
> - **IDs repeat once the list changes** (`todo.py:18`): new IDs are `len(todos) + 1`. If items are ever deleted or the file is edited by hand, two todos can end up with the same ID, and `mark_done` will then mark both. → Use `max(id) + 1` instead.
>
> #### Medium
> - **Bad input crashes or does nothing:**
>   - `done` with no argument or a non-number crashes with an `IndexError` or `ValueError`.
>   - `done 99` (an ID that doesn't exist) does nothing and says nothing.
>   - `add` with no text saves an empty todo.
>   - An unknown command quietly runs `list`.
>
>   → Use `argparse`, show a clear error, and exit with a non-zero code.
> - **The data file lives wherever you run the command** (`todo.py:6`): `Path("todos.json")` is relative, so running from another folder gives you a different todo list. It's also a hardcoded global, so tests can't point it somewhere else. → Pass the path in, or read it from an env var with a fixed default (e.g. in the home directory).
> - **The data file can be corrupted:** `save` overwrites `todos.json` directly, so a crash mid-write can leave it broken. `load` has no handling for bad JSON. → Write to a temp file and rename it over the original, and show a clear error when the JSON is bad.
>
> #### Low
> - **Test gaps:** `load`, `save`, `main` and the command-line paths have no tests, and there's nothing for the error cases above.
> - **Functions both change their input and return it** (`add` and `mark_done` modify the list and also return it). This reads as if they make a new list but they don't. → Pick one: change in place and return `None`, or return a new list.
> - **Todos are untyped dicts:** keys like `"id"`, `"title"` and `"done"` are repeated as strings everywhere. → A small `@dataclass` would catch typos and document the shape.
> - **Thin README:** it doesn't explain how to use the commands or where data is stored.
>
> ### Recommended next steps
> 1. Fix `pending()` so the tests pass. Do this now, because `list` currently shows the wrong items.
> 2. Base new IDs on `max(id) + 1` and add a test where an ID has been removed.
> 3. Switch to `argparse` with input checks and non-zero exit codes, and add tests for `main`.
> 4. Make the storage path configurable and the write safe against crashes, with tests that use a temp directory.
>
> I didn't change any code. I can fix 1 and 2 test-first if you want.

