local parsers = {
    "bash", "c", "cmake", "comment", "cpp", "css", "diff", "dockerfile", "html", "javascript", "json", "lua",
    "luadoc", "make", "markdown", "markdown_inline", "mermaid", "python", "query", "regex", "sql", "toml",
    "tsx", "typescript", "vim", "vimdoc", "yaml",
}

return {
    {
        "nvim-treesitter/nvim-treesitter",
        branch = "main",
        build = ":TSUpdate",
        lazy = false,
        config = function()
            -- Parsers get their own folder. It goes after this config on the runtimepath,
            -- so queries/cpp here still replaces the slow bundled rules.
            local dir = vim.fn.stdpath("data") .. "/parsers"
            require("nvim-treesitter").setup({ install_dir = dir })
            local rtp = vim.tbl_filter(function(entry) return entry ~= dir end, vim.opt.rtp:get())
            table.insert(rtp, 2, dir)
            vim.opt.rtp = rtp

            vim.treesitter.language.register("json", "jsonc")
            vim.g.python_indent = { open_paren = "shiftwidth()", closed_paren_align_last_line = false }

            local function start(buf, lang)
                if not vim.api.nvim_buf_is_valid(buf) or not pcall(vim.treesitter.start, buf, lang) then
                    return
                end
                for _, win in ipairs(vim.fn.win_findbuf(buf)) do
                    vim.wo[win][0].foldmethod = "expr"
                    vim.wo[win][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
                end
                -- Python keeps Vim's indent: the Treesitter one never dedents else/except
                if lang ~= "python" and vim.treesitter.query.get(lang, "indents") then
                    vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                end
            end

            -- C++ rules take about 0.3 s to compile, once per session. Show the file first.
            local slow = { cpp = true }
            vim.api.nvim_create_autocmd("FileType", {
                group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
                callback = function(event)
                    local lang = vim.treesitter.language.get_lang(event.match)
                    if vim.b[event.buf].bigfile or not lang then
                        return
                    end
                    if slow[lang] then
                        slow[lang] = nil
                        local function later()
                            vim.defer_fn(function() start(event.buf, lang) end, 20)
                        end
                        if vim.g.did_very_lazy then
                            later()
                        else -- still starting up: wait until the screen is drawn
                            vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = later })
                        end
                    else
                        start(event.buf, lang)
                    end
                end,
            })

            vim.api.nvim_create_autocmd("User", {
                pattern = "VeryLazy",
                once = true,
                callback = function()
                    vim.g.did_very_lazy = true
                    local installed = require("nvim-treesitter.config").get_installed("parsers")
                    local missing = vim.tbl_filter(function(lang)
                        return not vim.list_contains(installed, lang)
                    end, parsers)
                    if #missing > 0 then
                        require("nvim-treesitter").install(missing)
                    end
                end,
            })
        end,
    },
    {
        "nvim-treesitter/nvim-treesitter-textobjects",
        branch = "main",
        event = "VeryLazy",
        init = function()
            vim.g.no_python_maps = true
        end,
        config = function()
            require("nvim-treesitter-textobjects").setup({ move = { set_jumps = true } })
            for lhs, spec in pairs({
                ["]m"] = { "goto_next_start", "@function.outer", "Next function" },
                ["[m"] = { "goto_previous_start", "@function.outer", "Previous function" },
                ["]]"] = { "goto_next_start", "@class.outer", "Next class" },
                ["[["] = { "goto_previous_start", "@class.outer", "Previous class" },
            }) do
                vim.keymap.set({ "n", "x", "o" }, lhs, function()
                    require("nvim-treesitter-textobjects.move")[spec[1]](spec[2], "textobjects")
                end, { desc = spec[3] })
            end
        end,
    },
    {
        "nvim-treesitter/nvim-treesitter-context",
        event = "VeryLazy",
        opts = { max_lines = 3, multiline_threshold = 1 },
    },
    {
        "windwp/nvim-ts-autotag",
        ft = { "html", "javascriptreact", "typescriptreact" },
        opts = {},
    },
}
