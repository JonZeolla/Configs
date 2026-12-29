---
name: find-tmux-window
description: Find the tmux window that holds a PR or a branch. Use whenever the user gives a PR number, PR URL, or branch name and asks which tmux window, tab, or Claude session it is in — "find the tmux window for 8813", "which window is sign-in-refusal-messages", "where is PR 8900", "find the X session", "what window number is X". Also trigger on /find-tmux-window.
---

# Find a tmux window

Run one command, then report the window number. Do not explore further unless
it prints nothing.

```bash
~/.claude/skills/find-tmux-window/scripts/find-window.sh <pr-number | pr-url | branch | text>
```

Run a bare PR number from inside the repository the PR belongs to. A PR URL
works from anywhere.

## What it prints

One line per matching pane, tab-separated:

```
0:38  pane 0  new-database-user-rules  branch=sign-in-refusal-messages  claude=yes  /path/to/worktree
```

- `0:38` is `session:window`. That is the answer.
- `claude=yes` means a Claude Code process runs on that pane's terminal.
- A line that starts with `close` is a substring match, shown only when no
  pane is on the exact branch or window name. Say that it is a near match.
- For a PR it first prints the PR title, state, and branch.

Exit 1 means no window holds it. Say so plainly; a merged or closed PR whose
worktree is gone is the usual reason.

## Reply

Lead with the window, for example: **0:38 `new-database-user-rules`** (Claude
running). Add `tmux select-window -t 0:38` on its own line. Mention the PR
state only when it is not open. List every line when more than one matches.
