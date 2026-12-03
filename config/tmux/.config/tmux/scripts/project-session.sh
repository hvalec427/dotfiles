#!/usr/bin/env bash
# Open (or reattach to) the one tmux session for a dir.
#
#   project-session.sh [dir]           # `dev`: session with the project layout
#   project-session.sh --plain [dir]   # plain `tmux`: session with one shell
#
# Sessions are found by dir, not by name, so `tmux` and `dev` in the same dir
# share a session. The layout `dev` adds to it:
#   nvim      nvim on the left (70%), an empty shell on the right (30%)
#   claude    Claude Code
#   signalbox signalbox dashboard
# It's added once per session (marked by @layout), so windows you close stay
# closed on later runs.
set -euo pipefail

plain=false
if [ "${1:-}" = "--plain" ]; then plain=true; shift; fi

dir="$(cd "${1:-.}" && pwd)"

# The session for this dir: the one tagged with it, else one started in it.
find_session() {
  { tmux list-sessions -F '#{session_name}	#{@project_dir}	#{session_path}' 2>/dev/null || true; } |
    awk -F'\t' -v d="$dir" '
      $2 == d { print $1; found = 1; exit }
      $2 == "" && $3 == d && fallback == "" { fallback = $1 }
      END { if (!found && fallback != "") print fallback }'
}

# A free session name: the folder, then parent-folder, then a number.
# tmux session names can't contain "." or ":".
pick_name() {
  local base parent name n=2
  base="$(basename "$dir" | tr '.:' '__')"
  parent="$(basename "$(dirname "$dir")" | tr '.:' '__')"
  for name in "$base" "$parent-$base"; do
    tmux has-session -t "=$name" 2>/dev/null || { echo "$name"; return; }
  done
  while tmux has-session -t "=$parent-$base-$n" 2>/dev/null; do n=$((n + 1)); done
  echo "$parent-$base-$n"
}

add_layout() {
  local s="$1" nvim claude signalbox
  # Windows are targeted by ID: the session may already have windows with
  # these names, and a name matching more than one is "can't find window".
  # send-keys rather than running the command directly, so each window keeps a
  # shell when the program exits.
  nvim="$(tmux new-window -d -P -F '#{window_id}' -t "=$s:" -n nvim -c "$dir")"
  tmux split-window -d -h -l 30% -t "$nvim" -c "$dir"
  tmux send-keys -t "$nvim.0" "nvim" C-m

  claude="$(tmux new-window -d -P -F '#{window_id}' -t "=$s:" -n claude -c "$dir")"
  tmux send-keys -t "$claude" "claude" C-m

  signalbox="$(tmux new-window -d -P -F '#{window_id}' -t "=$s:" -n signalbox -c "$dir")"
  tmux send-keys -t "$signalbox" "signalbox up" C-m

  tmux set-option -t "=$s:" @layout 1
  tmux select-window -t "$nvim"
}

name="$(find_session)"
if [ -z "$name" ]; then
  name="$(pick_name)"
  tmux new-session -d -s "$name" -c "$dir"
  fresh=1
elif [[ "$name" =~ ^[0-9]+$ ]]; then
  # A session tmux numbered itself: name it after its dir now that it's adopted.
  new_name="$(pick_name)"
  tmux rename-session -t "=$name" "$new_name"
  name="$new_name"
fi
tmux set-option -t "=$name:" @project_dir "$dir"

if ! $plain && [ -z "$(tmux show-options -qv -t "=$name:" @layout)" ]; then
  add_layout "$name"
  # A session made just now has only its first, empty shell: drop it so the
  # layout's nvim window comes first.
  if [ "${fresh:-}" = 1 ]; then
    tmux kill-window -t "=$name:^"
  fi
fi

if [ -n "${TMUX:-}" ]; then
  tmux switch-client -t "=$name"
else
  tmux attach-session -t "=$name"
fi
