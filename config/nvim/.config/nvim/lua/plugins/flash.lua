-- Jump anywhere on screen: `ss` then type a couple of chars and the label.
-- `ss` because single `s` is mini.surround's prefix (sa/sd/sr) and `f` is the
-- picker prefix (ff/fg/fs...).
return {
  "folke/flash.nvim",
  event = "VeryLazy",
  opts = {},
  keys = {
    { "ss", mode = { "n", "x", "o" }, function() require("flash").jump() end, desc = "Flash jump" },
    { "S", mode = { "n", "x", "o" }, function() require("flash").treesitter() end, desc = "Flash treesitter select" },
    { "r", mode = "o", function() require("flash").remote() end, desc = "Flash remote" },
    { "R", mode = { "o", "x" }, function() require("flash").treesitter_search() end, desc = "Flash treesitter search" },
    { "<C-s>", mode = "c", function() require("flash").toggle() end, desc = "Toggle flash in / search" },
  },
}
