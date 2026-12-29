#!/usr/bin/env python3
"""Print the tmux window of the Claude session that made an artifact.

Usage: find-window.py <artifact-url | short id | slug uuid | title text>

Searches Claude Code transcripts for successful publish calls on the artifact,
then maps each session to its live tmux pane through ~/.claude/sessions.

Exit 0 when a session is found, 1 when none is, 2 on bad use.
"""

import json
import re
import subprocess
import sys
from pathlib import Path

CLAUDE = Path.home() / ".claude"
PROJECTS = CLAUDE / "projects"
WRITE_TOOL = re.compile(
    r"^Artifact$"
    r"|claude-artifacts__(publish_files|publish_version|create_from_type|edit_version)$"
    r"|Claude_Docs__(batch|create|update)$"
)
UUID = re.compile(r"[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}")
SHORT_ID = re.compile(r"[1-9A-HJ-NP-Za-km-z]{20,24}")
RANK = {"made": 0, "edited": 1, "mentioned": 2}


def parse_target(raw):
    """Return (needle, is_id)."""
    link = re.search(r"/artifact/([\w-]+)", raw)
    if link:
        return link[1], True
    return raw, bool(UUID.fullmatch(raw) or SHORT_ID.fullmatch(raw))


def transcripts(needle):
    cmd = ["rg", "-l", "-i", "-F", "--no-ignore", "--hidden", "-g", "*.jsonl", "--", needle, str(PROJECTS)]
    run = subprocess.run(cmd, capture_output=True, text=True)
    if run.returncode > 1:
        # rg also exits 2 when one file vanished mid-search; its matches still stand.
        print(run.stderr.strip(), file=sys.stderr)
    return [Path(line) for line in run.stdout.splitlines()]


def result_record(entry, block):
    """The published artifact's own fields, never those of the type it came from."""
    structured = entry.get("toolUseResult")
    if isinstance(structured, dict) and structured.get("url"):
        return structured
    content = block.get("content")
    texts = [content] if isinstance(content, str) else [
        part.get("text", "") for part in content or [] if isinstance(part, dict)
    ]
    for text in texts:
        try:
            data = json.loads(text)
        except ValueError:
            continue
        if isinstance(data, dict) and data.get("url"):
            return data
    # Docs tools and older results answer in prose.
    link = re.search(r"https://claude\.ai/[\w/-]*artifact/[\w-]+", "\n".join(texts))
    return {"url": link[0]} if link else {}


def scan(path, needle, is_id):
    """Yield (role, title, url, timestamp) for each artifact the file wrote that matches."""
    calls = {}
    with path.open(errors="replace") as lines:
        for line in lines:
            if '"tool_use' not in line and '"tool_result"' not in line:
                continue
            try:
                entry = json.loads(line)
            except ValueError:
                continue  # A live session can be midway through its last line.
            message = entry.get("message")
            content = message.get("content") if isinstance(message, dict) else None
            for block in content if isinstance(content, list) else []:
                if not isinstance(block, dict):
                    continue
                if block.get("type") == "tool_use" and WRITE_TOOL.search(block["name"]):
                    calls[block["id"]] = (block["name"], block["input"])
                elif block.get("type") == "tool_result" and block.get("tool_use_id") in calls:
                    name, given = calls[block["tool_use_id"]]
                    if block.get("is_error"):
                        continue
                    if name == "Artifact" and given.get("action", "publish") != "publish":
                        continue
                    record = result_record(entry, block)
                    url = record.get("url", "")
                    title = record.get("title") or given.get("title") or ""
                    if is_id:
                        ids = (url.rsplit("/", 1)[-1], record.get("slug"), record.get("artifact_id"))
                        if needle not in ids:
                            continue
                    elif not url or needle.lower() not in title.lower():
                        continue
                    if name.endswith("create_from_type"):
                        edited = False
                    elif name == "Artifact":
                        edited = bool(record.get("updated") or given.get("url"))
                    elif "Claude_Docs" in name:
                        edited = "create" not in (given.get("container") or {}) and not name.endswith("create")
                    else:
                        edited = bool(given.get("slug"))
                    yield "edited" if edited else "made", title, url, entry.get("timestamp") or ""


def session_id(path):
    """Subagent transcripts sit under their parent session's folder."""
    parts = path.relative_to(PROJECTS).parts
    return parts[1].removesuffix(".jsonl")


def session_cwd(path):
    with path.open(errors="replace") as lines:
        for line in lines:
            found = re.search(r'"cwd":"([^"]+)"', line)
            if found:
                return found[1]
    return ""


def panes():
    fmt = "\x1f".join(
        ["#{pane_id}", "#{session_name}:#{window_index}", "#{window_name}", "#{pane_current_path}"]
    )
    run = subprocess.run(["tmux", "list-panes", "-a", "-F", fmt], capture_output=True, text=True)
    if run.returncode:
        print(f"tmux: {run.stderr.strip()}", file=sys.stderr)
    return [line.split("\x1f") for line in run.stdout.splitlines()]


def live_sessions():
    """Map session id to tmux pane id for Claude processes still running."""
    live = {}
    for path in (CLAUDE / "sessions").glob("*.json"):
        try:
            data = json.loads(path.read_text())
        except (OSError, ValueError):
            continue  # Rewritten or removed by its owner while we read.
        alive = subprocess.run(["ps", "-p", str(data.get("pid"))], capture_output=True).returncode == 0
        if alive and data.get("tmux"):
            live[data["sessionId"]] = data["tmux"].rsplit(".", 1)[-1]
    return live


def main():
    if len(sys.argv) != 2 or not sys.argv[1].strip():
        print(f"usage: {Path(sys.argv[0]).name} <artifact-url | id | slug | title text>", file=sys.stderr)
        return 2
    needle, is_id = parse_target(sys.argv[1].strip())

    found = {}
    for path in transcripts(needle):
        sid = session_id(path)
        writes = list(scan(path, needle, is_id))
        if not writes and is_id:
            writes = [("mentioned", "", "", "")]
        for role, title, url, when in writes:
            key = (sid, url if not is_id else "")
            row = found.setdefault(key, {"role": role, "title": "", "url": "", "when": "", "path": path})
            if RANK[role] < RANK[row["role"]]:
                row["role"] = role
            row["title"] = title or row["title"]
            row["url"] = url or row["url"]
            row["when"] = max(row["when"], when)

    # A mention is a clue only when no transcript holds the publish call.
    if any(row["role"] != "mentioned" for row in found.values()):
        found = {key: row for key, row in found.items() if row["role"] != "mentioned"}
    if not found:
        print(f"no session made an artifact matching: {needle}", file=sys.stderr)
        return 1

    live, all_panes = live_sessions(), panes()
    ordered = sorted(found.items(), key=lambda item: item[1]["when"], reverse=True)
    for (sid, _), row in sorted(ordered, key=lambda item: RANK[item[1]["role"]]):
        cwd = session_cwd(row["path"])
        windows = [pane for pane in all_panes if pane[0] == live.get(sid)]
        state = "live"
        if not windows:
            windows, state = [pane for pane in all_panes if cwd and pane[3] == cwd], "same-directory"
        if not windows:
            windows, state = [["", "-", "-", cwd]], "closed"
        for _, window, name, _ in windows:
            print("\t".join([window, name, row["role"], state, row["when"][:16] or "-",
                             row["title"] or "-", row["url"] or "-", f"session={sid}", f"cwd={cwd}"]))
    return 0


if __name__ == "__main__":
    sys.exit(main())
