local opt = vim.opt

-- Appearance
opt.background = "dark"
opt.termguicolors = true
opt.number = true
opt.relativenumber = true
opt.signcolumn = "yes"
opt.cursorline = true
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.wrap = false
opt.breakindent = true
opt.showmode = false
opt.cmdheight = 0
opt.laststatus = 3
opt.showtabline = 2
opt.winborder = "rounded"
opt.pumheight = 10
opt.fillchars:append({ eob = " ", diff = "╱", foldopen = "\u{f078}", foldclose = "\u{f054}", foldsep = " " })
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣", extends = "›", precedes = "‹" }

-- Indentation (.editorconfig files override this per project)
opt.expandtab = true
opt.shiftwidth = 4
opt.tabstop = 4
opt.softtabstop = 4
opt.shiftround = true
opt.smartindent = true

-- Search
opt.ignorecase = true
opt.smartcase = true
opt.inccommand = "split"
opt.grepprg = "rg --vimgrep --smart-case --hidden"
opt.grepformat = "%f:%l:%c:%m"

-- Windows
opt.splitright = true
opt.splitbelow = true
opt.splitkeep = "screen"
opt.virtualedit = "block"

-- Files
opt.swapfile = false
opt.undofile = true
opt.undolevels = 10000
opt.confirm = true
opt.autowrite = true
opt.shada = "!,'100,<0,s10,h"
opt.sessionoptions = "buffers,curdir,folds,help,tabpages,winsize,terminal"

-- Behaviour
opt.clipboard = "unnamedplus"
opt.updatetime = 250
opt.timeoutlen = 300
opt.synmaxcol = 300
opt.shortmess:append("cIFW")
opt.jumpoptions:append("view")
opt.diffopt:append("linematch:60")
opt.spelloptions = "camel"

-- Folds come from Treesitter (see plugins/treesitter.lua) and start open
opt.foldlevel = 99
opt.foldlevelstart = 99
opt.foldtext = ""
