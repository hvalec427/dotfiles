-- Paint color literals (#rrggbb, rgb(), hsl(), Tailwind classes) with the
-- color they name. catgoose's fork is the maintained one.
return {
  "catgoose/nvim-colorizer.lua",
  event = { "BufReadPre", "BufNewFile" },
  opts = {
    user_default_options = {
      names = false, -- don't color words like "red" or "blue" in prose
      css = true,
      tailwind = true,
    },
  },
}
