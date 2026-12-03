-- Branch of nvim's cwd, not of the current buffer's file, so it also shows on
-- the start screen and in scratch buffers (lualine's "branch" needs a file).
-- Cached and refreshed on the events that can change it.
local branch = ""
local function refresh_branch()
  vim.system({ "git", "branch", "--show-current" }, { cwd = vim.fn.getcwd(), text = true }, function(r)
    branch = r.code == 0 and vim.trim(r.stdout) or ""
  end)
end
refresh_branch()
vim.api.nvim_create_autocmd({ "DirChanged", "FocusGained", "BufWritePost", "TermLeave" }, {
  callback = refresh_branch,
})

-- tmux session name, or the cwd's folder name outside tmux.
local session = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
if vim.env.TMUX then
  local name = vim.fn.system({ "tmux", "display-message", "-p", "#S" })
  if vim.v.shell_error == 0 then session = vim.trim(name) end
end

return {
  "nvim-lualine/lualine.nvim",
  dependencies = { "nvim-mini/mini.icons" },
  config = function()
    require("lualine").setup({
      options = {
        theme = "gruvbox-material",
        section_separators = "",
        component_separators = "",
      },
      sections = {
        lualine_a = { "mode" },
        -- With vim-tpipeline this bar sits in the tmux status bar.
        lualine_b = { function() return session end },
        lualine_c = { function() return branch ~= "" and " " .. branch or "" end },
        lualine_x = {
          "encoding",
          { "filetype", icon_only = true },
          { "filename", path = 1 },
        },
        lualine_y = { "progress" },
        lualine_z = { "location" },
      },
    })
  end,
}

