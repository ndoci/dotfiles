-- General settings
vim.g.mapleader = " "
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.termguicolors = true
vim.opt.clipboard = "unnamedplus"
vim.opt.mouse = "a"
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.undofile = true
vim.opt.autoread = true
vim.opt.scrolloff = 8
vim.opt.wrap = true
vim.opt.linebreak = true
vim.opt.signcolumn = "yes"

-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
    vim.fn.system({
        "git", "clone", "--filter=blob:none",
        "https://github.com/folke/lazy.nvim.git",
        "--branch=stable", lazypath
    })
end

vim.opt.rtp:prepend(lazypath)

-- Plugins
require("lazy").setup({
    {
        "rose-pine/neovim",
        name = "rose-pine",
        priority = 1000,
        opts = { variant = "moon", styles = { transparency = true, italic = false } },
        config = function(_, opts)
            require("rose-pine").setup(opts)
            vim.cmd("colorscheme rose-pine-moon")
        end,
    },
    -- TEMP DISABLED: tokyonight
    -- {
    --     "folke/tokyonight.nvim",
    --     priority = 1000,
    --     opts = { transparent = true, styles = { comments = { italic = false } } },
    --     config = function(_, opts)
    --         require("tokyonight").setup(opts)
    --     vim.cmd("colorscheme tokyonight-night")
    --     end,
    -- },
    {
        "MeanderingProgrammer/render-markdown.nvim",
        dependencies = { "nvim-mini/mini.icons" },
        ft = { "markdown" },
        opts = {
            heading = { width = "full" },
            code = { width = "block", right_pad = 2 },
        },
    },
})

-- Detect changes made by coding agents
vim.api.nvim_create_autocmd(
    { "FocusGained", "BufEnter", "CursorHold" },
    { command = "checktime" }
)
