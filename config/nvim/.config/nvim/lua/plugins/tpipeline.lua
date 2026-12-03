-- Embed the nvim statusline (lualine) into the tmux status bar, so there is
-- one bar at the top instead of one per tool. tpipeline hides nvim's own
-- statusline (laststatus=0) and, with restore on, puts the tmux bar's own
-- status-left/right back when nvim loses focus or quits.
return {
  "vimpostor/vim-tpipeline",
  lazy = false,
  init = function()
    vim.g.tpipeline_restore = 1
    vim.g.tpipeline_clearstl = 1
  end,
  cond = function() return vim.env.TMUX ~= nil end,
}
