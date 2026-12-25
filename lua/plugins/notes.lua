return {
    -- Notebooks and ML cells. Loads with the first cell you run.
    {
        "benlubas/molten-nvim",
        build = function()
            require("lazy").load({ plugins = { "molten-nvim" } }) -- it must be on the runtimepath to register
            vim.cmd("UpdateRemotePlugins")
        end,
        keys = {
            { "<leader>mm", function() require("util.notebook").run_cell() end, desc = "Run cell" },
            { "<leader>mc", function() require("util.notebook").run_cell(true) end, desc = "Run cell, go to next" },
            { "<leader>mu", function() require("util.notebook").run_above() end, desc = "Run up to here" },
            { "<leader>ml", function() require("util.notebook").run_line() end, desc = "Run line" },
            { "<leader>mm", function() require("util.notebook").run_selection() end, mode = "x", desc = "Run selection" },
            { "<leader>mn", function() require("util.notebook").insert_cell() end, desc = "New cell below" },
            { "<leader>mk", function() require("util.notebook").start() end, desc = "Start kernel" },
            { "<leader>mv", function() require("util.python").pick() end, desc = "Choose Python environment" },
            { "<leader>mo", "<cmd>noautocmd MoltenEnterOutput<cr>", desc = "Open output" },
            { "<leader>mh", "<cmd>MoltenHideOutput<cr>", desc = "Hide output" },
            { "<leader>md", "<cmd>MoltenDelete<cr>", desc = "Delete output" },
            { "<leader>mx", "<cmd>MoltenInterrupt<cr>", desc = "Interrupt" },
            { "<leader>mr", "<cmd>MoltenRestart!<cr>", desc = "Restart kernel" },
        },
        init = function()
            vim.g.molten_image_provider = "snacks.nvim"
            vim.g.molten_virt_text_output = true
            vim.g.molten_virt_lines_off_by_1 = true
            vim.g.molten_auto_open_output = false
            vim.g.molten_wrap_output = true

            local group = vim.api.nvim_create_augroup("user_notebook", { clear = true })
            vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
                group = group,
                pattern = "*.ipynb",
                callback = function(event)
                    require("util.notebook").open(event.buf, vim.fn.fnamemodify(event.file, ":p"))
                end,
            })
            vim.api.nvim_create_autocmd("BufWritePost", {
                group = group,
                pattern = "*.py",
                callback = function(event)
                    require("util.notebook").saved(event.buf, vim.fn.fnamemodify(event.file, ":p"))
                end,
            })
            vim.api.nvim_create_autocmd("VimLeavePre", {
                group = group,
                callback = function()
                    if package.loaded["util.notebook"] then
                        require("util.notebook").flush()
                    end
                end,
            })
            vim.api.nvim_create_autocmd("FileType", {
                group = group,
                pattern = "python",
                callback = function(event)
                    for lhs, step in pairs({ ["]c"] = 1, ["[c"] = -1 }) do
                        vim.keymap.set("n", lhs, function()
                            require("util.notebook").jump(step)
                        end, { buffer = event.buf, desc = step == 1 and "Next cell" or "Previous cell" })
                    end
                end,
            })
        end,
        config = function()
            vim.env.JUPYTER_RUNTIME_DIR = vim.fn.expand("~/.local/share/jupyter/runtime")
            vim.fn.mkdir(vim.env.JUPYTER_RUNTIME_DIR, "p")
            vim.cmd("runtime plugin/rplugin.vim")
        end,
    },

    -- System design notes
    {
        "MeanderingProgrammer/render-markdown.nvim",
        ft = "markdown",
        keys = { { "<leader>nr", "<cmd>RenderMarkdown toggle<cr>", desc = "Toggle rendering" } },
        opts = {
            heading = { sign = false },
            code = { sign = false, width = "block", right_pad = 1 },
            completions = { blink = { enabled = true } },
        },
    },
    {
        "iamcco/markdown-preview.nvim",
        ft = "markdown",
        cmd = "MarkdownPreviewToggle",
        build = "cd app && npx --yes yarn install --frozen-lockfile",
        keys = { { "<leader>np", "<cmd>MarkdownPreviewToggle<cr>", ft = "markdown", desc = "Preview in browser" } },
        init = function()
            vim.g.mkdp_auto_close = 0
            vim.g.mkdp_theme = "dark"
        end,
    },

    -- Databases: only for .sql files
    {
        "tpope/vim-dadbod",
        ft = { "sql", "mysql" },
        dependencies = {
            { "kristijanhusak/vim-dadbod-completion", ft = { "sql", "mysql" } },
            "kristijanhusak/vim-dadbod-ui",
        },
        init = function()
            vim.g.db_ui_use_nerd_fonts = 1
            vim.api.nvim_create_autocmd("FileType", {
                group = vim.api.nvim_create_augroup("user_sql", { clear = true }),
                pattern = { "sql", "mysql" },
                callback = function(event)
                    local function map(lhs, rhs, desc)
                        vim.keymap.set("n", lhs, rhs, { buffer = event.buf, desc = desc })
                    end
                    map("<leader>rs", function() require("util.dadbod").select_database() end, "SQL: choose database")
                    map("<leader>ri", function() require("util.dadbod").view_table_schema() end, "SQL: table schema")
                    map("<leader>ru", "<cmd>DBUIToggle<cr>", "SQL: database browser")
                end,
            })
        end,
    },
}
