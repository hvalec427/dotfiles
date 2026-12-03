-- <Tab> in insert mode jumps past the closing bracket/quote the cursor is in.
-- Insert mode only, so normal-mode <Tab> (alternate file) is untouched. When
-- the blink menu is open its own <Tab> (select_next) wins; these mappings run
-- as blink's fallback when the menu is closed.
--
-- tabout's treesitter lookup misses the commonest case, an empty pair from
-- mini.pairs like `(|)`, and inserts a tab instead. So when the next char is
-- a closer we step over it ourselves, and only otherwise ask tabout.
local closers = { [")"] = true, ["]"] = true, ["}"] = true, ['"'] = true, ["'"] = true, ["`"] = true, [">"] = true }

return {
  "abecodes/tabout.nvim",
  event = "InsertCharPre",
  dependencies = { "nvim-treesitter/nvim-treesitter" },
  opts = {
    -- Mapped below instead: blink's fallback can't trigger <Plug> mappings.
    tabkey = "",
    backwards_tabkey = "",
    act_as_tab = true,
    completion = false, -- blink handles <Tab> while its menu is open
  },
  config = function(_, opts)
    require("tabout").setup(opts)

    vim.keymap.set("i", "<Tab>", function()
      local row, col = unpack(vim.api.nvim_win_get_cursor(0))
      local next_char = vim.api.nvim_get_current_line():sub(col + 1, col + 1)
      if closers[next_char] then
        vim.api.nvim_win_set_cursor(0, { row, col + 1 })
      else
        require("tabout").tabout()
      end
    end, { desc = "Tab out of brackets/quotes" })

    vim.keymap.set("i", "<S-Tab>", function()
      require("tabout").taboutBack()
    end, { desc = "Tab back into brackets/quotes" })
  end,
}
