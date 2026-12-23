# ensure we're running under zsh before continuing
[[ -n "$ZSH_VERSION" ]] || return 0

# homebrew
eval "$(/opt/homebrew/bin/brew shellenv)"

# zinit (plugin manager; cloned by install.sh via repos.txt)
ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
if [[ -f "$ZINIT_HOME/zinit.zsh" ]]; then
  source "$ZINIT_HOME/zinit.zsh"

  # plugins: fzf-tab must load after compinit but before the widget-wrapping
  # plugins (autosuggestions, syntax-highlighting)
  zinit light zsh-users/zsh-completions
  autoload -Uz compinit && compinit
  zinit cdreplay -q
  zinit light Aloxaf/fzf-tab
  zinit light zsh-users/zsh-autosuggestions
  zinit light zsh-users/zsh-syntax-highlighting
fi

# nvm
export NVM_DIR="$([ -z "${XDG_CONFIG_HOME-}" ] && printf %s "${HOME}/.nvm" || printf %s "${XDG_CONFIG_HOME}/nvm")"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# rbenv
export PATH="$HOME/.rbenv/bin:$PATH"
eval "$(rbenv init -)"

# jenv
eval "$(jenv init -)"

# pyenv
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - zsh)"

DOTFILES_ROOT="$HOME/dev/dotfiles"
PRIVATE_TMUX_SESSIONS="$DOTFILES_ROOT/private/tmux/sessions"

alias ls="eza"
alias ll="eza -la --icons --git --group-directories-first"
alias lt="eza --tree --level=2 --icons"
alias l="eza -1"

eval "$(zoxide init zsh)"
alias cd="z"

alias cat="bat"

# same picker as tmux prefix+s: switch to (or attach) an open session
alias s="$HOME/.config/tmux/scripts/session-picker.sh"
# tmux session for the current dir (nvim+shell, claude, signalbox); reattaches if it exists
alias dev="$HOME/.config/tmux/scripts/project-session.sh"
# bare `tmux` outside tmux joins this dir's session (the one `dev` uses too)
# instead of starting a new numbered one; with arguments it's plain tmux
tmux() {
  if [ $# -eq 0 ] && [ -z "$TMUX" ]; then
    "$HOME/.config/tmux/scripts/project-session.sh" --plain
  else
    command tmux "$@"
  fi
}
alias lg="lazygit"
alias v="nvim"
