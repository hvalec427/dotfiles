#!/usr/bin/env bash
# Open (or reattach to) the tmux session for a project dir.
#
#   project-session.sh [dir]   # dir defaults to the current one
#
# First run creates three windows in the dir:
#   nvim      nvim on the left (70%), an empty shell on the right (30%)
#   claude    Claude Code
#   signalbox signalbox dashboard
# Later runs attach to that same session instead of making a new one.
set -euo pipefail

dir="$(cd "${1:-.}" && pwd)"
# tmux session names can't contain "." or ":".
name="$(basename "$dir" | tr '.:' '__')"

# Two projects with the same folder name get told apart by their parent dir.
existing_dir="$(tmux show-options -qv -t "=$name:" @project_dir 2>/dev/null || true)"
if [ -n "$existing_dir" ] && [ "$existing_dir" != "$dir" ]; then
  name="$(basename "$(dirname "$dir")" | tr '.:' '__')-$name"
fi

if ! tmux has-session -t "=$name" 2>/dev/null; then
  tmux new-session -d -s "$name" -n nvim -c "$dir"
  tmux set-option -t "=$name:" @project_dir "$dir"

  tmux split-window -h -l 30% -t "=$name:nvim" -c "$dir"
  tmux send-keys -t "=$name:nvim.0" "nvim" C-m
  tmux select-pane -t "=$name:nvim.0"

  # send-keys rather than running the command directly, so the window keeps a
  # shell when the program exits.
  tmux new-window -d -t "=$name:" -n claude -c "$dir"
  tmux send-keys -t "=$name:claude" "claude" C-m

  tmux new-window -d -t "=$name:" -n signalbox -c "$dir"
  tmux send-keys -t "=$name:signalbox" "signalbox up" C-m

  tmux select-window -t "=$name:nvim"
fi

if [ -n "${TMUX:-}" ]; then
  tmux switch-client -t "=$name"
else
  tmux attach-session -t "=$name"
fi
