#!/usr/bin/env bash
# Pick one of the open tmux sessions and switch to it (attach when run outside
# tmux). New sessions come from `dev`, not from here.
set -uo pipefail

SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"

# Most recently used first, the session you're in last, so the top entry is
# the previous session and Enter right away jumps back to it. Sessions tmux
# named itself (0, 1, ...) are shown by their dir instead. Field 1 is the real
# name, hidden, used to switch/kill; field 2 is what's shown.
emit_list() {
  local current=""
  [ -n "${TMUX:-}" ] && current="$(tmux display-message -p '#S')"
  tmux list-sessions -F '#{session_last_attached}	#{session_name}	#{session_path}	#{session_windows}' 2>/dev/null |
    awk -F'\t' -v cur="$current" 'BEGIN { OFS = "\t" } { print ($2 == cur), $0 }' |
    sort -t$'\t' -k1,1n -k2,2nr | cut -f3- |
    while IFS=$'\t' read -r name path windows; do
      label="$name"
      [[ "$name" =~ ^[0-9]+$ ]] && label="${path/#$HOME/~}"
      printf '%s\t%s\t\033[38;5;240m%s win\033[0m\n' "$name" "$label" "$windows"
    done
}

if [ "${1:-}" = "--list" ]; then
  emit_list
  exit 0
fi

choice="$(emit_list | fzf \
  --ansi --layout=reverse --delimiter='\t' --with-nth=2.. \
  --border-label ' sessions ' --prompt '  ' \
  --header 'enter switch  ·  ^d kill  ·  tab/⇧tab move' --header-first \
  --bind 'tab:down,btab:up' \
  --bind "ctrl-d:execute-silent(tmux kill-session -t ={1} 2>/dev/null)+reload($SELF --list)" \
  --preview-window 'right:60%' \
  --preview 'tmux capture-pane -ep -t ={1}: 2>/dev/null')"

[ -n "$choice" ] || exit 0

name="$(printf '%s' "$choice" | cut -f1)"
if [ -n "${TMUX:-}" ]; then
  tmux switch-client -t "=$name"
else
  tmux attach-session -t "=$name"
fi
