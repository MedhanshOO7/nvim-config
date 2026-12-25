-- Plugin-specific keys live next to their plugin in lua/plugins.
local function map(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { desc = desc, silent = true })
end
local function pick(source, opts)
    return function()
        Snacks.picker[source](opts)
    end
end

-- Everyday
map("i", "jj", "<Esc>", "Leave insert mode")
map({ "n", "i", "x" }, "<C-s>", function() require("util.save")() end, "Format and save")
map("n", "<Esc>", "<cmd>nohlsearch<cr>", "Clear search highlight")
map("n", "<leader>q", "<cmd>quit<cr>", "Quit window")
map("n", "<leader>e", function() Snacks.explorer() end, "File explorer")
map("n", "<leader><space>", pick("smart"), "Find file")
map("n", "<leader>/", pick("grep"), "Search text")
map("n", "<leader>:", pick("commands"), "Commands")
map("n", "<leader>?", pick("keymaps"), "All keymaps")
map({ "n", "i", "t" }, "<C-`>", function()
    Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 0.35 } })
end, "Toggle terminal")

-- Find
map("n", "<leader>ff", pick("files"), "Files")
map("n", "<leader>fg", pick("grep"), "Text in project")
map({ "n", "x" }, "<leader>fw", pick("grep_word"), "Word or selection")
map("n", "<leader>f/", pick("lines"), "Text in this file")
map("n", "<leader>fb", pick("buffers"), "Open buffers")
map("n", "<leader>fr", pick("recent"), "Recent files")
map("n", "<leader>fp", pick("projects"), "Projects")
map("n", "<leader>fs", function()
    local lsp = #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/documentSymbol" }) > 0
    Snacks.picker[lsp and "lsp_symbols" or "treesitter"]()
end, "Symbols in this file")
map("n", "<leader>fS", pick("lsp_workspace_symbols"), "Symbols in project")
map("n", "<leader>fd", pick("diagnostics"), "Problems")
map("n", "<leader>ft", pick("grep", { search = [[\b(TODO|FIXME|HACK|NOTE)\b]], live = false }), "TODO comments")
map("n", "<leader>fu", pick("undo"), "Undo history")
map("n", "<leader>fy", pick("registers"), "Registers")
map("n", "<leader>fh", pick("help"), "Help")
map("n", "<leader>fk", pick("keymaps"), "Keymaps")
map("n", "<leader>f.", pick("resume"), "Reopen last search")

-- Code, run and build (LSP keys are set in plugins/lsp.lua, CMake in plugins/build.lua)
map({ "n", "x" }, "<leader>cf", function()
    require("conform").format({ async = true, lsp_format = "fallback" })
end, "Format")
map("n", "<leader>rr", function() require("util.run").file() end, "Run file")
map("x", "<leader>rr", function() require("util.run").selection() end, "Run selection")
map("n", "<leader>ra", function() require("util.run").file_with_args() end, "Run with arguments")
map("n", "<leader>rl", function() require("util.run").again() end, "Run last again")
map("n", "<leader>rc", function() require("util.run").close() end, "Close output")

-- Buffers
map("n", "<S-l>", "<cmd>bnext<cr>", "Next buffer")
map("n", "<S-h>", "<cmd>bprevious<cr>", "Previous buffer")
map("n", "<leader>bd", function() Snacks.bufdelete() end, "Close buffer")
map("n", "<leader>bo", function() Snacks.bufdelete.other() end, "Close other buffers")
map("n", "<leader>bb", "<cmd>buffer #<cr>", "Last buffer")

-- Windows
map("n", "<leader>wv", "<cmd>vsplit<cr>", "Split right")
map("n", "<leader>wh", "<cmd>split<cr>", "Split below")
map("n", "<leader>wc", "<cmd>close<cr>", "Close window")
map("n", "<leader>wo", "<cmd>only<cr>", "Close other windows")
map("n", "<leader>w=", "<cmd>wincmd =<cr>", "Equal sizes")
map("n", "<leader>wm", function() Snacks.zen.zoom() end, "Maximize")

-- Git (more in plugins/git.lua)
map("n", "<leader>gl", function() Snacks.lazygit() end, "Lazygit")
map({ "n", "x" }, "<leader>go", function() Snacks.gitbrowse() end, "Open on GitHub")

-- Notes and diagrams
map("n", "<leader>nd", function() require("util.notes").insert("design") end, "Design doc template")
map("n", "<leader>na", function() require("util.notes").insert("architecture") end, "Architecture diagram")
map("n", "<leader>ns", function() require("util.notes").insert("sequence") end, "Sequence diagram")
map("n", "<leader>ni", function() Snacks.image.hover() end, "Show diagram or image")
map("n", "<leader>nh", function() Snacks.notifier.show_history() end, "Notification history")

-- Editing
map("x", "J", ":m '>+1<cr>gv=gv", "Move selection down")
map("x", "K", ":m '<-2<cr>gv=gv", "Move selection up")
map("x", "<", "<gv", "Indent left")
map("x", ">", ">gv", "Indent right")
map("n", "J", "mzJ`z", "Join lines")
map("n", "<C-d>", "<C-d>zz", "Half page down")
map("n", "<C-u>", "<C-u>zz", "Half page up")
map("i", "<C-Left>", "<C-o>b", "Word left")
map("i", "<C-Right>", "<C-o>w", "Word right")
for _, key in ipairs({ "<Up>", "<Down>", "<Left>", "<Right>" }) do
    map({ "n", "x", "i" }, key, "<nop>", "Disabled, use hjkl")
end

-- Toggles
local function toggle(lhs, name, get, set)
    Snacks.toggle({ name = name, get = get, set = set }):map("<leader>u" .. lhs)
end
local function global(lhs, name, key, default)
    toggle(lhs, name, function()
        if vim.g[key] == nil then
            return default
        end
        return vim.g[key]
    end, function(on)
        vim.g[key] = on
    end)
end
global("f", "Format on save", "format_on_save", false)
global("a", "Autosave", "autosave", true)
toggle("c", "Copilot", function()
    return not (package.loaded["copilot.client"] and require("copilot.client").is_disabled())
end, function(on)
    vim.cmd("Copilot " .. (on and "enable" or "disable"))
end)
vim.keymap.set("n", "<leader>at", "<leader>uc", { remap = true, desc = "Toggle Copilot" })
toggle("x", "Sticky function header", function()
    return require("treesitter-context").enabled()
end, function(on)
    require("treesitter-context")[on and "enable" or "disable"]()
end)
Snacks.toggle.diagnostics():map("<leader>ud")
Snacks.toggle.inlay_hints():map("<leader>uh")
Snacks.toggle.option("relativenumber", { name = "Relative numbers" }):map("<leader>ul")
Snacks.toggle.option("spell", { name = "Spelling" }):map("<leader>us")
Snacks.toggle.option("wrap", { name = "Wrap" }):map("<leader>uw")
Snacks.toggle.zen():map("<leader>uz")
map("n", "<leader>ut", function() require("config.theme").pick() end, "Theme")
map("n", "<leader>uy", function() require("config.theme").toggle_transparency() end, "Toggle transparency")
map("n", "<leader>up", "<cmd>Lazy<cr>", "Plugins")
