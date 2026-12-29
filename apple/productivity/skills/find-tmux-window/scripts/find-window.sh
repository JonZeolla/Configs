#!/usr/bin/env bash
# Print the tmux window(s) that hold a branch or a PR's branch.
#
# Usage: find-window.sh <pr-number | pr-url | branch | text>
#
# A pane matches when the git branch checked out at its current directory is
# the target, or its window is named after the target. With no exact match,
# it falls back to a case-insensitive substring match on branch, window name,
# and directory name, and labels those lines "close".
#
# Exit 0 with one line per matching pane, 1 when nothing matches, 2 on bad use.
set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
  echo "usage: $(basename "$0") <pr-number | pr-url | branch | text>" >&2
  exit 2
fi

target="${1#\#}"
pr_note=""

# A PR URL carries its own repository; a bare number uses the current one.
if [[ "$target" =~ ^https?://[^/]+/([^/]+/[^/]+)/pull/([0-9]+) ]]; then
  pr_repo=(--repo "${BASH_REMATCH[1]}")
  pr_number="${BASH_REMATCH[2]}"
elif [[ "$target" =~ ^[0-9]+$ ]]; then
  pr_repo=()
  pr_number="$target"
else
  pr_number=""
fi

if [[ -n "$pr_number" ]]; then
  pr_line="$(gh pr view "$pr_number" ${pr_repo[@]+"${pr_repo[@]}"} \
    --json headRefName,state,title \
    --jq '[.headRefName, .state, .title] | @tsv')"
  IFS=$'\t' read -r target pr_state pr_title <<<"$pr_line"
  pr_note="PR #${pr_number} (${pr_state}): ${pr_title}"
  echo "${pr_note}"
  echo "branch: ${target}"
fi

lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
target_lc="$(lower "$target")"

exact=""
close=""
sep=$'\x1f'

while IFS="$sep" read -r window pane name tty path; do
  branch="$(git -C "$path" symbolic-ref --short -q HEAD 2>/dev/null || true)"

  if ps -t "${tty#/dev/}" -o args= 2>/dev/null | grep -Eq '(^|/)claude( |$)'; then
    claude="yes"
  else
    claude="no"
  fi

  line="$(printf '%s\tpane %s\t%s\tbranch=%s\tclaude=%s\t%s' \
    "$window" "$pane" "$name" "${branch:--}" "$claude" "$path")"

  if [[ "$branch" == "$target" || "$name" == "$target" ]]; then
    exact+="${line}"$'\n'
  elif [[ "$(lower "$branch")" == *"$target_lc"* \
    || "$(lower "$name")" == *"$target_lc"* \
    || "$(lower "$(basename "$path")")" == *"$target_lc"* ]]; then
    close+="close\t${line}"$'\n'
  fi
done < <(tmux list-panes -a -F \
  "#{session_name}:#{window_index}${sep}#{pane_index}${sep}#{window_name}${sep}#{pane_tty}${sep}#{pane_current_path}")

if [[ -n "$exact" ]]; then
  printf '%s' "$exact"
elif [[ -n "$close" ]]; then
  printf '%b' "$close"
else
  echo "no tmux window for: ${target}" >&2
  exit 1
fi
