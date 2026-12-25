return {
    -- Themes: only the active one is loaded
    { "EdenEast/nightfox.nvim" },
    { "folke/tokyonight.nvim" },
    { "catppuccin/nvim", name = "catppuccin" },
    { "rebelot/kanagawa.nvim" },

    {
        "folke/snacks.nvim",
        priority = 1000,
        lazy = false,
        opts = {
            bigfile = { enabled = true, size = 512 * 1024 },
            quickfile = { enabled = true, exclude = { "latex", "cpp" } }, -- C++ is highlighted just after it opens
            input = { enabled = true },
            notifier = { enabled = true, timeout = 2500 },
            indent = { enabled = true, animate = { enabled = false } },
            words = { enabled = true },
            statuscolumn = { enabled = true, left = { "sign" }, right = { "git" } },
            explorer = { enabled = true, replace_netrw = true },
            image = {
                enabled = true,
                doc = { inline = true, float = true, max_width = 100, max_height = 40 },
                convert = { notify = false },
            },
            picker = {
                enabled = true,
                ui_select = true,
                sources = {
                    files = { hidden = true },
                    grep = { hidden = true },
                    smart = { hidden = true },
                    explorer = { hidden = true, layout = { layout = { width = 30 } } },
                },
            },
            dashboard = {
                enabled = true,
                preset = {
                    header = "N E O V I M\n\nWork hard, stay humble.",
                    keys = {
                        { icon = "\u{f002} ", key = "f", desc = "Find file", action = ":lua Snacks.picker.smart()" },
                        { icon = "\u{f031} ", key = "g", desc = "Search text", action = ":lua Snacks.picker.grep()" },
                        { icon = "\u{f017} ", key = "r", desc = "Recent files", action = ":lua Snacks.picker.recent()" },
                        { icon = "\u{f0e2} ", key = "s", desc = "Restore session", section = "session" },
                        { icon = "\u{f15b} ", key = "n", desc = "New file", action = ":ene | startinsert" },
                        { icon = "\u{f011} ", key = "q", desc = "Quit", action = ":qa" },
                    },
                },
                sections = {
                    { section = "header" },
                    { section = "keys", gap = 1, padding = 1 },
                    { section = "recent_files", title = "Recent", cwd = true, indent = 2, padding = 1 },
                },
            },
        },
    },

    -- Icons, statusline, buffer line and text objects from one library
    {
        "nvim-mini/mini.nvim",
        lazy = false,
        config = function()
            require("mini.icons").setup()
            MiniIcons.mock_nvim_web_devicons()
            require("mini.tabline").setup()

            local statusline = require("mini.statusline")
            local function kernel()
                if not package.loaded["molten.status"] and vim.fn.exists("*MoltenStatusLineKernels") == 0 then
                    return ""
                end
                local ok, name = pcall(vim.fn.MoltenStatusLineKernels, true)
                return ok and name ~= "" and "\u{e606} " .. name or ""
            end
            statusline.setup({
                content = {
                    active = function()
                        local mode, mode_hl = statusline.section_mode({ trunc_width = 100 })
                        local git = vim.b.gitsigns_head and "\u{e0a0} " .. vim.b.gitsigns_head or ""
                        local macro = vim.fn.reg_recording()
                        return statusline.combine_groups({
                            { hl = mode_hl, strings = { mode } },
                            { hl = "MiniStatuslineDevinfo", strings = { git, vim.b.gitsigns_status or "" } },
                            "%<",
                            { hl = "MiniStatuslineFilename", strings = { vim.bo.buftype == "terminal" and "terminal" or "%f%m%r" } },
                            "%=",
                            { hl = "MiniStatuslineFilename", strings = {
                                macro ~= "" and "recording @" .. macro or "",
                                vim.diagnostic.status(),
                                kernel(),
                            } },
                            { hl = "MiniStatuslineFileinfo", strings = { vim.bo.filetype } },
                            { hl = mode_hl, strings = { "%l:%c" } },
                        })
                    end,
                },
            })

            vim.api.nvim_create_autocmd("User", {
                pattern = "VeryLazy",
                once = true,
                callback = function()
                    local ai = require("mini.ai")
                    ai.setup({
                        n_lines = 500,
                        custom_textobjects = {
                            f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
                            c = ai.gen_spec.treesitter({ a = "@class.outer", i = "@class.inner" }),
                            o = ai.gen_spec.treesitter({
                                a = { "@block.outer", "@conditional.outer", "@loop.outer" },
                                i = { "@block.inner", "@conditional.inner", "@loop.inner" },
                            }),
                            u = ai.gen_spec.function_call(),
                        },
                    })
                end,
            })
        end,
    },

    {
        "folke/which-key.nvim",
        event = "VeryLazy",
        opts = {
            preset = "helix",
            delay = 300,
            spec = {
                { "<leader>a", group = "AI", mode = { "n", "x" } },
                { "<leader>b", group = "Buffers" },
                { "<leader>c", group = "Code", mode = { "n", "x" } },
                { "<leader>d", group = "Debug" },
                { "<leader>f", group = "Find" },
                { "<leader>g", group = "Git", mode = { "n", "x" } },
                { "<leader>k", group = "Phone (KDE Connect)", mode = { "n", "x" } },
                { "<leader>m", group = "ML cells", mode = { "n", "x" } },
                { "<leader>n", group = "Notes and diagrams" },
                { "<leader>r", group = "Run and build", mode = { "n", "x" } },
                { "<leader>t", group = "Tests" },
                { "<leader>u", group = "Toggles" },
                { "<leader>w", group = "Windows and sessions" },
            },
        },
    },
}
