-- Start screen shown when nvim opens with no file: ASCII art, the project dir
-- and its git branch, nothing else. It's a plain read-only buffer with no
-- mappings of its own, so every normal keymap (ff, fg, <leader>n...) works on
-- it straight away, and opening a file replaces (and wipes) it.
local art = {
  [==[.----------------------------------------------------.]==],
  [==[|  .----------------------------------------------.  |]==],
  [==[|  |                                              |  |]==],
  [==[|  |  $ nvim .                                    |  |]==],
  [==[|  |                                              |  |]==],
  [==[|  |  > loading config .......... ok              |  |]==],
  [==[|  |  > plugins ................. ok              |  |]==],
  [==[|  |  > treesitter .............. ok              |  |]==],
  [==[|  |  > lsp ..................... ok              |  |]==],
  [==[|  |                                              |  |]==],
  [==[|  |  > ready_                                    |  |]==],
  [==[|  |                                              |  |]==],
  [==[|  '----------------------------------------------'  |]==],
  [==[|                                                    |]==],
  [==[|  o o                                        [===]  |]==],
  [==['----------------------------------------------------']==],
  [==[                    |____________|]==],
  [==[          .--------------------------------.]==],
  [==[         / [][][][][][][][][][][][][][][][] \]==],
  [==[        / [][][][][][][][][][][][][][][][][] \]==],
  [==[       '--------------------------------------']==],
}

local ns = vim.api.nvim_create_namespace("dashboard")

local function render(buf)
  local win = vim.fn.bufwinid(buf)
  if win == -1 then return end

  local cwd = vim.fn.getcwd()
  local branch = vim.fn.systemlist({ "git", "-C", cwd, "branch", "--show-current" })[1]
  local has_branch = vim.v.shell_error == 0 and branch and branch ~= ""

  local info = { "  " .. vim.fn.fnamemodify(cwd, ":~") }
  if has_branch then info[#info + 1] = "  " .. branch end

  local art_width = 0
  for _, l in ipairs(art) do art_width = math.max(art_width, vim.fn.strdisplaywidth(l)) end

  local win_width = vim.api.nvim_win_get_width(win)
  local left = string.rep(" ", math.max(0, math.floor((win_width - art_width) / 2)))
  local function centered(text)
    return string.rep(" ", math.max(0, math.floor((win_width - vim.fn.strdisplaywidth(text)) / 2))) .. text
  end

  local body = {}
  for _, l in ipairs(art) do body[#body + 1] = left .. l end
  body[#body + 1] = ""
  for _, l in ipairs(info) do body[#body + 1] = centered(l) end

  local top = math.max(0, math.floor((vim.api.nvim_win_get_height(win) - #body) / 2))
  local lines = {}
  for _ = 1, top do lines[#lines + 1] = "" end
  vim.list_extend(lines, body)

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false

  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for i = top, top + #art - 1 do
    vim.api.nvim_buf_set_extmark(buf, ns, i, 0, { line_hl_group = "Function" })
  end
  for i = top + #art + 1, #lines - 1 do
    vim.api.nvim_buf_set_extmark(buf, ns, i, 0, { line_hl_group = "Comment" })
  end
end

vim.api.nvim_create_autocmd("VimEnter", {
  desc = "Show the start screen when nvim opens with no file",
  once = true,
  callback = function()
    local buf = vim.api.nvim_get_current_buf()
    if vim.fn.argc() > 0 or vim.api.nvim_buf_get_name(buf) ~= ""
      or vim.bo[buf].modified or vim.api.nvim_buf_line_count(buf) > 1 then
      return
    end

    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].buflisted = false
    vim.bo[buf].swapfile = false
    vim.bo[buf].filetype = "dashboard"
    -- setlocal: these only stick to the dashboard, the next buffer gets the defaults.
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
    vim.opt_local.signcolumn = "no"
    vim.opt_local.cursorline = false
    vim.opt_local.list = false

    render(buf)
    vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, {
      buffer = buf,
      callback = function() render(buf) end,
    })
  end,
})
