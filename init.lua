-- Neovim config for C, C++, Python/ML, JavaScript and system design notes.
-- Layout: lua/config (core), lua/plugins (one file per topic), lua/util (helpers).
vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Tools installed by Mason, cargo and uv
vim.g.mason_root = vim.fn.expand("~/.local/share/nvim/mason")
for _, dir in ipairs({ "~/.cargo/bin", "~/.local/bin", vim.g.mason_root .. "/bin" }) do
    dir = vim.fn.expand(dir)
    if not (":" .. vim.env.PATH .. ":"):find(":" .. dir .. ":", 1, true) then
        vim.env.PATH = dir .. ":" .. vim.env.PATH
    end
end

vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.python3_host_prog = vim.fn.expand("~/.venvs/neovim/bin/python")

require("config.options")
require("config.autocmds")
require("config.lazy")
require("config.theme").setup()
require("config.keymaps")

-- Messages in a corner window instead of "Press ENTER" prompts (experimental in 0.13).
-- Delete this line if messages ever misbehave.
pcall(function() require("vim._core.ui2").enable({ msg = { targets = { default = "msg" } } }) end)
