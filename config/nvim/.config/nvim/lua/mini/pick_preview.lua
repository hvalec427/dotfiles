-- Side-by-side live preview for mini.pick.
--
-- mini.pick combines everything into a single window, so its built-in preview
-- (<Tab>) *replaces* the match list rather than sitting next to it. This module
-- fakes a two-pane layout: the picker's own window is squeezed into a left pane
-- (via `window.config`, which mini re-applies on every refresh) and a separate,
-- non-focusable float on the right shows the current item's contents, updated as
-- you navigate. Rendering reuses `MiniPick.default_preview`, so we get treesitter
-- highlighting and automatic scroll-to-line for grep results for free.

local M = {}
local uv = vim.uv or vim.loop

local BOX_W, BOX_H = 0.85, 0.85 -- overall footprint (fraction of screen)
local LEFT_FRAC = 0.42          -- side by side: list pane share of the inner width
local TOP_FRAC = 0.55           -- stacked: preview pane share of the inner height
local GAP = 2                   -- columns between the two panes side by side

-- CursorMoved does not fire while mini.pick runs its blocking getcharstr loop,
-- so navigation is detected by polling the list window's cursor line on a libuv
-- timer (the same mechanism mini uses for its own lost-focus tracker). Query
-- changes are caught separately via the MiniPickMatch event.
local POLL_MS = 80

local state = { win = nil, poll = nil, debounce = nil, last_key = nil }

-- "side" puts the preview right of the list, "stacked" puts it above. Module
-- state, so a toggled layout sticks for later pickers in the session.
local layout = "side"

-- Geometry for both panes, kept in one place so they never drift apart.
-- Returns (list_config, preview_config) for `nvim_open_win`/`window.config`.
local function geometry()
  local W = vim.o.columns
  local H = vim.o.lines - vim.o.cmdheight
  local total_w = math.floor(W * BOX_W)
  local total_h = math.floor(H * BOX_H)
  local x0 = math.floor((W - total_w) / 2)
  local y0 = math.floor((H - total_h) / 2)

  local list = { relative = "editor", anchor = "NW", border = "rounded" }
  local preview = {
    relative = "editor",
    anchor = "NW",
    border = "rounded",
    focusable = false,
    style = "minimal",
    zindex = 250,
  }

  if layout == "stacked" then
    -- Preview on top, list below, both full width. Each pane spends 2 rows on
    -- its rounded border; the boxes touch with no gap row.
    local inner = total_h - 4
    local top_h = math.max(3, math.floor(inner * TOP_FRAC))
    local bot_h = math.max(3, inner - top_h)
    local width = math.max(20, total_w - 2)
    preview.row, preview.col, preview.width, preview.height = y0 + 1, x0 + 1, width, top_h
    -- top border (1) + preview content + bottom border (1) + list top border (1)
    list.row, list.col, list.width, list.height = y0 + top_h + 3, x0 + 1, width, bot_h
    return list, preview
  end

  -- `inner` is the sum of both panes' *content* widths (each pane also spends
  -- 2 columns on its rounded border, plus GAP between the two boxes).
  local inner = total_w - 4 - GAP
  local left_w = math.max(20, math.floor(inner * LEFT_FRAC))
  local right_w = math.max(20, inner - left_w)
  local row = y0 + 1
  local height = math.max(3, total_h - 2)

  list.row, list.col, list.width, list.height = row, x0 + 1, left_w, height
  -- left border (1) + left content + left border (1) + GAP + right border (1)
  preview.row, preview.col, preview.width, preview.height = row, x0 + left_w + 3 + GAP, right_w, height
  return list, preview
end

-- `window.config` for mini.pick's list window.
function M.win_config()
  local list = geometry()
  return list
end

-- Scroll the (non-focusable) preview float by half a page. `dir` is 1 (down) or
-- -1 (up). Meant to be bound to picker mappings, so it forces a redraw itself
-- (mini.pick's getcharstr loop won't repaint on its own).
function M.scroll(dir)
  if not (state.win and vim.api.nvim_win_is_valid(state.win)) then return end
  vim.api.nvim_win_call(state.win, function()
    local height = vim.api.nvim_win_get_height(0)
    local step = math.max(1, math.floor(height / 2)) * dir
    local last = vim.api.nvim_buf_line_count(0)
    local view = vim.fn.winsaveview()
    view.topline = math.max(1, math.min(view.topline + step, last))
    view.lnum = math.max(1, math.min(view.lnum + step, last))
    vim.fn.winrestview(view)
  end)
  pcall(vim.cmd.redraw)
end

local MiniPick
local function mp()
  MiniPick = MiniPick or require("mini.pick")
  return MiniPick
end

-- Short, tilde-relative label for the float title.
local function item_label(item)
  if item == nil then return "" end
  if type(item) == "table" then
    if item.text then return item.text end
    if item.bufnr then return vim.fn.fnamemodify(vim.api.nvim_buf_get_name(item.bufnr), ":~:.") end
    return ""
  end
  -- Strip any grep location suffix (path is NUL-separated from lnum/col/text).
  local path = tostring(item):gsub("%z.*$", "")
  return vim.fn.fnamemodify(path, ":~:.")
end

-- Identity used to skip redundant repaints. Unlike the label it must stay
-- distinct across grep hits in the same file, so it keeps the location suffix.
-- It also includes the match region (col/end_col): a live-grep narrowing like
-- "func" -> "funct" keeps the same line and start column, so without end_col the
-- key would collide and the preview would keep highlighting the shorter match.
local function item_key(item)
  if item == nil then return "\0nil" end
  if type(item) == "table" then
    return table.concat({
      item.text or "", tostring(item.bufnr), tostring(item.path),
      tostring(item.lnum), tostring(item.col), tostring(item.end_col),
    }, "\0")
  end
  return tostring(item)
end

local function ensure_win()
  if state.win and vim.api.nvim_win_is_valid(state.win) then return true end
  local _, right = geometry()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local ok, win = pcall(vim.api.nvim_open_win, buf, false, vim.tbl_extend("force", right, { noautocmd = true }))
  if not ok then return false end
  state.win = win
  vim.wo[win].wrap = false
  vim.wo[win].cursorline = false
  vim.wo[win].winhighlight = "NormalFloat:Normal,FloatBorder:MiniPickBorder"
  return true
end

local function do_update()
  if not mp().is_picker_active() then return end
  if not ensure_win() then return end

  local matches = mp().get_picker_matches()
  local item = matches and matches.current or nil

  -- Skip redundant repaints (poll and MiniPickMatch can both fire for the same
  -- item) to avoid flicker and needless file reads.
  local key = item_key(item)
  if key == state.last_key then return end
  state.last_key = key

  -- Fresh buffer per render so treesitter/filetype from a previous item never
  -- bleeds through; the outgoing buffer is wiped automatically (bufhidden).
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_win_set_buf(state.win, buf)

  local _, right = geometry()
  right.title = " " .. item_label(item) .. " "
  right.title_pos = "center"
  pcall(vim.api.nvim_win_set_config, state.win, right)

  if item ~= nil then
    -- Honor a picker's own `source.preview` (e.g. the git-status picker renders
    -- a diff); otherwise use default_preview, which finds this window via
    -- bufwinid(buf) and scrolls it to the target line for grep hits.
    local opts = mp().get_picker_opts()
    local preview = opts and opts.source and opts.source.preview
    if type(preview) ~= "function" then preview = mp().default_preview end
    pcall(preview, buf, item)
  end

  -- mini.pick blocks in getcharstr() and repaints only via explicit redraws, so
  -- our buffer write is invisible until forced; without this the preview trails
  -- the selection by one step (and is blank until the first move).
  pcall(vim.cmd.redraw)
end

-- Flip between side-by-side and stacked panes. Meant to be bound to a picker
-- mapping; the choice carries over to later pickers.
function M.toggle_layout()
  layout = layout == "side" and "stacked" or "side"
  if not mp().is_picker_active() then return end
  local list, preview = geometry()
  -- mini.pick re-applies window.config only on its own refreshes, so move both
  -- windows now, carrying over the titles/footers already set on them.
  local function move(win, cfg)
    if not (win and vim.api.nvim_win_is_valid(win)) then return end
    local cur = vim.api.nvim_win_get_config(win)
    if cur.title then cfg.title, cfg.title_pos = cur.title, cur.title_pos end
    if cur.footer then cfg.footer, cfg.footer_pos = cur.footer, cur.footer_pos end
    pcall(vim.api.nvim_win_set_config, win, cfg)
  end
  move(mp().get_picker_state().windows.main, list)
  move(state.win, preview)
  pcall(vim.cmd.redraw)
end

local function schedule_update()
  if not state.debounce then return end
  state.debounce:stop()
  state.debounce:start(25, 0, vim.schedule_wrap(do_update))
end

-- Runs on the poll timer during the picker loop. Repaint is driven off the
-- current item itself (do_update dedups via item_key), so it can never trail
-- the selection the way gating on a separately-updated cursor line did.
local function poll_tick()
  if not mp().is_picker_active() then return end
  do_update()
end

function M.setup()
  local group = vim.api.nvim_create_augroup("MiniPickSidePreview", { clear = true })
  if not state.debounce then state.debounce = uv.new_timer() end
  if not state.poll then state.poll = uv.new_timer() end

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "MiniPickStart",
    callback = function()
      state.last_key = nil
      ensure_win()
      state.poll:stop()
      state.poll:start(POLL_MS, POLL_MS, vim.schedule_wrap(poll_tick))
      vim.schedule(do_update)
    end,
  })

  -- Query changes (and initial item load) can move the current item without
  -- moving the cursor line; MiniPickMatch covers those.
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "MiniPickMatch",
    callback = schedule_update,
  })

  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "MiniPickStop",
    callback = function()
      if state.poll then state.poll:stop() end
      if state.debounce then state.debounce:stop() end
      if state.win and vim.api.nvim_win_is_valid(state.win) then
        pcall(vim.api.nvim_win_close, state.win, true)
      end
      state.win = nil
    end,
  })

  vim.api.nvim_create_autocmd("VimResized", {
    group = group,
    callback = function()
      if state.win and vim.api.nvim_win_is_valid(state.win) then
        local _, right = geometry()
        pcall(vim.api.nvim_win_set_config, state.win, right)
      end
    end,
  })
end

return M
