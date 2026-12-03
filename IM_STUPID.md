# I'm stupid and I forgot my keymaps

## tmux — layouts

| Key | Layout |
|-----|--------|
| `prefix` `Alt-1` | even-horizontal (side by side) |
| `prefix` `Alt-2` | even-vertical (stacked) |
| `prefix` `Alt-3` | main-horizontal (big pane on top) |
| `prefix` `Alt-4` | main-vertical (big pane on left) |
| `prefix` `Alt-5` | tiled (grid) |
| `prefix` `Space` | cycle through layouts |

Big pane size = `main-pane-width 80%`. Mirror a layout: focus the pane you want big, then `prefix` `Alt-4`.

## tmux — moving panes around

| Key | Action |
|-----|--------|
| `prefix` `}` | swap with next pane |
| `prefix` `{` | swap with prev pane |
| `prefix` `Ctrl-o` | rotate panes |

## tmux — resizing panes

| Key | Action |
|-----|--------|
| `prefix` `H` | resize left (repeatable) |
| `prefix` `J` | resize down (repeatable) |
| `prefix` `K` | resize up (repeatable) |
| `prefix` `L` | resize right (repeatable) |

## tmux — splits & windows

| Key | Action |
|-----|--------|
| `prefix` `"` | split **horizontally** — new pane below (stacked) |
| `prefix` `%` | split **vertically** — new pane to the right (side by side) |
| `prefix` `c` | new window |
| `Alt-Shift-h` | prev window |
| `Alt-Shift-l` | next window |
| `prefix` `s` | switch between open sessions (^d kills one) |
| `dev` (shell) | session for the current dir: nvim + shell, claude, signalbox; reattaches if it exists |
| `tmux` (shell, no args) | join the current dir's session (same one `dev` uses), or start a plain one |

New panes open in the current pane's directory.

## tmux — closing panes & windows

| Key | Action |
|-----|--------|
| `prefix` `x` | kill current **pane** (confirm) |
| `prefix` `&` | kill current **window** (confirm) |

## nvim — splits

| Key | Action |
|-----|--------|
| `Ctrl-w` `s` | split **horizontally** — new window below (stacked) |
| `Ctrl-w` `v` | split **vertically** — new window to the right (side by side) |
| `Ctrl-w` `+` / `-` | resize height |
| `Ctrl-w` `>` / `<` | resize width |

## nvim — closing splits & buffers

| Key | Action |
|-----|--------|
| `Ctrl-w` `q` | close current split |
| `Ctrl-w` `o` | close all other panes |

## nvim — search & replace

| Command | Action |
|---------|--------|
| `:%s/Waldo/Wizard Whitebeard/gc` | replace every `Waldo` with `Wizard Whitebeard` in the file, confirming each (`c`) |
| `<leader>rn` | LSP rename symbol under cursor (across the project) |


## nvim — jumping, commenting, surround

| Key | Action |
|-----|--------|
| `ss` + chars + label | flash: jump anywhere on screen |
| `S` | flash: select a treesitter node |
| `gcc` / `gc{motion}` | toggle line comment |
| `gbc` / `gb{motion}` | toggle block comment |
| `sa{motion}{char}` | surround: add (`saiw"` wraps a word in quotes) |
| `sd{char}` / `sr{old}{new}` | surround: delete / replace |
| `Tab` / `S-Tab` (insert) | tab out of / back into brackets and quotes |
