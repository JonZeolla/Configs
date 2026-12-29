---
name: find-artifact-window
description: Find the tmux window of the Claude session that made an artifact. Use whenever the user gives a claude.ai artifact link, artifact id, or artifact title and asks which session, tmux window, or tab it came from — "which window made this artifact", "find the session for https://claude.ai/artifact/…", "where did the proposal mockups come from", "what tmux window is this artifact in". Also trigger on /find-artifact-window. For a PR or branch, use find-tmux-window.
---

# Find the tmux window that made an artifact

Run one command, then report the window number. Do not explore further unless
it prints nothing, and do not open the artifact.

```bash
~/.claude/skills/find-artifact-window/scripts/find-window.py '<artifact-url | id | slug | title text>'
```

Quote the argument. A `#page-…` ending on the link is fine.

## What it prints

One line per matching session and window, tab-separated, best match first:

```
0:36  requirements-on-stop  made  live  2026-12-28T19:28  Proposal sources mockups  https://claude.ai/artifact/…  session=…  cwd=…
```

- `0:36` is `session:window`. That is the answer.
- `made` created the artifact, `edited` published a later version, `mentioned`
  only refers to it (shown only when no transcript holds a publish call).
- `live`: that session is running in that window now.
- `same-directory`: the session is no longer running, but this window is in its
  directory. Say that it is a near match.
- `closed`: no window. Give `cd <cwd> && claude --resume <session>`.
- The time is the last publish, in UTC.

Exit 1 means no transcript on this Mac made it. Say so plainly; it was made on
claude.ai, on another machine, or its transcript was cleaned up.

## Reply

Lead with the window, for example: **0:36 `requirements-on-stop`** (made it,
still running). Add `tmux select-window -t 0:36` on its own line. List every
line when more than one matches.
