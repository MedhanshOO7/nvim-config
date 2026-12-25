-- Not the default "lazy" folder: that one still holds the previous config's plugins,
-- and herdr and kitty load files from it.
local root = vim.fn.stdpath("data") .. "/plugins"
local path = root .. "/lazy.nvim"
if not vim.uv.fs_stat(path) then
    local out = vim.fn.system({
        "git", "clone", "--filter=blob:none", "--branch=stable",
        "https://github.com/folke/lazy.nvim.git", path,
    })
    if vim.v.shell_error ~= 0 then
        error("Could not install lazy.nvim:\n" .. out)
    end
end
vim.opt.rtp:prepend(path)

require("lazy").setup({
    root = root,
    spec = { { import = "plugins" } },
    defaults = { lazy = true },
    rocks = { enabled = false },
    change_detection = { notify = false },
    performance = {
        rtp = {
            disabled_plugins = {
                "gzip", "matchit", "netrwPlugin", "spellfile", "tarPlugin", "tohtml", "tutor", "zipPlugin",
                "rplugin", -- only Molten needs it; plugins/notebook.lua loads it on demand
            },
        },
    },
})
