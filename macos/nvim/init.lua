vim.cmd("syntax enable")
vim.cmd("filetype plugin indent on")
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.termguicolors = true
vim.cmd("packadd rose-pine")
require("rose-pine").setup({
  dark_variant = "moon",
  dim_inactive_windows = false,
  extend_background_behind_borders = false,
  styles = { italic = false, transparency = true },
})
vim.cmd("colorscheme rose-pine-moon")

