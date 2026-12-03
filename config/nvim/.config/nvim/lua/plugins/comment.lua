-- gcc / gc{motion} line comments, gbc / gb{motion} block comments.
-- ts-context-commentstring picks the right syntax inside embedded languages
-- (JSX in .tsx, <script> in .svelte/.html).
return {
  "numToStr/Comment.nvim",
  event = { "BufReadPost", "BufNewFile" },
  dependencies = {
    {
      "JoosepAlviste/nvim-ts-context-commentstring",
      opts = { enable_autocmd = false },
    },
  },
  config = function()
    require("Comment").setup({
      pre_hook = require("ts_context_commentstring.integrations.comment_nvim").create_pre_hook(),
    })
  end,
}
