"""Turn examples/run.sh output into a markdown transcript.

Usage: python3 examples/transcript.py <title> <prompt> <without.jsonl> <with.jsonl> \\
           [<followup> <without-t2.jsonl> <with-t2.jsonl>] > examples/<name>.md

Local paths and the username are replaced; check the result before committing it.
"""
import getpass
import json
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def scrub(text, cwd):
    for d in {cwd, os.path.realpath(cwd)}:
        text = text.replace(d, "<project>")
    text = text.replace(REPO, "<workflow-skills>")
    text = re.sub(r"/(?:private/)?(?:var/folders|tmp)/[^\s\"'`]+", "<tmp>", text)
    text = text.replace(os.path.expanduser("~"), "~")
    user = getpass.getuser()
    return re.sub(rf"\b{re.escape(user)}\b", "user", text)


def turn(path, prompt):
    """Render one headless session: its prompt, tool calls and final answer."""
    events = [json.loads(line) for line in open(path) if line.strip()]
    init = next(e for e in events if e.get("type") == "system" and e.get("subtype") == "init")
    result = next((e for e in events if e.get("type") == "result"), {})
    skills, body = [], []
    for e in events:
        if e.get("type") == "assistant":
            for c in e["message"]["content"]:
                if c.get("type") == "tool_use":
                    if c["name"] == "Skill":
                        skills.append(c["input"].get("skill"))
                    body.append(f"**Tool call** `{c['name']}`: `{json.dumps(c['input'], ensure_ascii=False)}`\n")
        elif e.get("type") == "user":
            content = e["message"]["content"]
            if isinstance(content, str):
                continue
            for c in content:
                if c.get("type") == "tool_result":
                    out = c.get("content")
                    if isinstance(out, list):
                        out = "\n".join(x.get("text", "") for x in out if isinstance(x, dict))
                    out = (out or "").rstrip().replace("```", "ʼʼʼ")
                    body.append(f"<details><summary>Tool result</summary>\n\n```\n{out}\n```\n</details>\n")
    final = (result.get("result") or "").rstrip()
    lines = [
        *([f"**Prompt:** {prompt}\n"] if prompt else []),
        *body,
        "**Assistant:**\n",
        "\n".join("> " + l if l else ">" for l in final.splitlines()),
        "",
    ]
    return init, result, skills, "\n".join(lines)


def section(label, turns):
    """turns: [(path, prompt), ...], one per headless session of the same conversation."""
    rendered = [turn(path, prompt) for path, prompt in turns]
    init = rendered[0][0]
    skills = [s for r in rendered for s in r[2]]
    stats = "; then ".join(f"{r[1].get('num_turns')}, stop: `{r[1].get('subtype')}`" for r in rendered)
    lines = [
        f"## {label}\n",
        f"- Model: `{init.get('model')}`, Claude Code `{init.get('claude_code_version')}`",
        f"- Skills invoked: {', '.join(f'`{s}`' for s in skills) or 'none'}",
        f"- Turns: {stats}\n",
        *(r[3] for r in rendered),
    ]
    return scrub("\n".join(lines), init.get("cwd", ""))


# A second user message is optional: <followup> <without-t2.jsonl> <with-t2.jsonl>
title, prompt, without, with_ = sys.argv[1:5]
followup = sys.argv[5:8]
print(f"# Transcript: {title}, with and without the plugin\n")
print("Setup and method: [README](README.md).\n")
for label, first, second in (("Without workflow-skills", without, followup[1:2]),
                             ("With workflow-skills", with_, followup[2:3])):
    turns = [(first, prompt)] + [(path, followup[0]) for path in second]
    print(section(label, turns))
