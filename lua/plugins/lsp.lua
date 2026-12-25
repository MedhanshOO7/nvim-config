-- Servers and formatters :MasonEnsure installs
local tools = {
    "clangd", "clang-format", "codelldb", "ty", "basedpyright", "ruff", "debugpy", "vtsls", "eslint-lsp",
    "prettierd", "js-debug-adapter", "lua-language-server", "stylua", "bash-language-server",
    "shellcheck", "shfmt", "json-lsp", "html-lsp", "css-lsp", "sqls", "sql-formatter",
}

local servers = {
    clangd = {
        cmd = {
            "clangd", "--background-index", "--clang-tidy", "--completion-style=detailed",
            "--function-arg-placeholders=0", "--header-insertion=iwyu", "--fallback-style=LLVM",
            "--pch-storage=memory", "--log=error",
            "--query-driver=/usr/bin/*gcc*,/usr/bin/*g++*,/usr/bin/clang*,/usr/bin/arm-none-eabi-*",
        },
        filetypes = { "c", "cpp" },
    },
    basedpyright = {
        before_init = function(_, config)
            local python = require("util.python").find(config.root_dir)
            if python then
                config.settings.python = { pythonPath = python }
            end
        end,
        settings = {
            basedpyright = {
                analysis = {
                    diagnosticMode = "openFilesOnly",
                    typeCheckingMode = "standard",
                    inlayHints = { variableTypes = false, functionReturnTypes = false },
                },
            },
        },
    },
    ty = {
        settings = {
            ty = {
                inlayHints = { variableTypes = false },
                -- Suggesting names from every installed package made each new word slow.
                -- <leader>ca on an undefined name still offers to import it.
                completions = { autoImport = false },
            },
        },
        before_init = function(_, config)
            local python = require("util.python").find(config.root_dir)
            if python then
                config.settings.ty.configuration = { environment = { python = python } }
            end
        end,
    },
    ruff = {}, -- lint and import fixes, faster than a separate linter
    vtsls = {
        settings = {
            typescript = { inlayHints = { parameterNames = { enabled = "literals" } } },
            javascript = { inlayHints = { parameterNames = { enabled = "literals" } } },
        },
    },
    eslint = { settings = { run = "onSave" } },
    lua_ls = { settings = { Lua = { workspace = { checkThirdParty = false }, telemetry = { enable = false } } } },
    bashls = { filetypes = { "sh", "bash", "zsh" } },
    jsonls = {},
    html = { filetypes = { "html" } },
    cssls = {},
    sqls = {
        root_dir = function(_, on_dir)
            on_dir(vim.fn.getcwd())
        end,
    },
}

return {
    {
        "neovim/nvim-lspconfig",
        event = { "BufReadPre", "BufNewFile" },
        config = function()
            vim.diagnostic.config({
                severity_sort = true,
                update_in_insert = false,
                underline = { severity = { min = vim.diagnostic.severity.WARN } },
                virtual_text = { spacing = 2, prefix = "●", source = "if_many" },
                float = { source = "if_many" },
                signs = {
                    text = {
                        [vim.diagnostic.severity.ERROR] = "\u{f057}",
                        [vim.diagnostic.severity.WARN] = "\u{f071}",
                        [vim.diagnostic.severity.HINT] = "\u{f0eb}",
                        [vim.diagnostic.severity.INFO] = "\u{f05a}",
                    },
                },
            })

            -- Static, so opening a file does not load the completion plugin
            vim.lsp.config("*", {
                capabilities = {
                    textDocument = {
                        completion = {
                            completionItem = {
                                snippetSupport = true,
                                commitCharactersSupport = false,
                                documentationFormat = { "markdown", "plaintext" },
                                deprecatedSupport = true,
                                preselectSupport = false,
                                insertReplaceSupport = true,
                                labelDetailsSupport = true,
                                resolveSupport = {
                                    properties = { "documentation", "detail", "additionalTextEdits", "command", "data" },
                                },
                            },
                            contextSupport = true,
                        },
                    },
                },
            })
            for name, config in pairs(servers) do
                vim.lsp.config(name, config)
            end
            -- ty starts about 7x faster. Set vim.g.python_lsp = "basedpyright" in init.lua to go back.
            local unused = vim.g.python_lsp == "basedpyright" and "ty" or "basedpyright"
            vim.lsp.enable(vim.tbl_filter(function(name)
                return name ~= unused
            end, vim.tbl_keys(servers)))

            vim.api.nvim_create_autocmd("LspAttach", {
                group = vim.api.nvim_create_augroup("user_lsp", { clear = true }),
                callback = function(event)
                    local client = assert(vim.lsp.get_client_by_id(event.data.client_id))
                    if client.name == "copilot" then
                        return
                    end
                    if client.name == "ruff" then
                        client.server_capabilities.hoverProvider = false
                    end
                    if client:supports_method("textDocument/inlayHint") and vim.g.inlay_hints ~= false then
                        vim.lsp.inlay_hint.enable(true, { bufnr = event.buf })
                    end
                    local function map(lhs, rhs, desc, mode)
                        vim.keymap.set(mode or "n", lhs, rhs, { buffer = event.buf, desc = desc })
                    end
                    map("gd", function() Snacks.picker.lsp_definitions() end, "Go to definition")
                    map("gD", vim.lsp.buf.declaration, "Go to declaration")
                    map("gr", function() Snacks.picker.lsp_references() end, "References")
                    map("gi", function() Snacks.picker.lsp_implementations() end, "Implementations")
                    map("gy", function() Snacks.picker.lsp_type_definitions() end, "Type definition")
                    map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "x" })
                    map("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
                    map("<leader>cd", vim.diagnostic.open_float, "Explain problem on this line")
                    map("<leader>ck", vim.lsp.buf.signature_help, "Signature help")
                    map("<leader>cl", "<cmd>lsp restart<cr>", "Restart language servers")
                    if client.name == "clangd" then
                        map("<leader>ch", "<cmd>LspClangdSwitchSourceHeader<cr>", "Switch source/header")
                    end
                end,
            })

            -- One progress line per server, instead of a new message each time
            vim.api.nvim_create_autocmd("LspProgress", {
                group = "user_lsp",
                callback = function(event)
                    local client = vim.lsp.get_client_by_id(event.data.client_id)
                    local value = event.data.params.value
                    if not client or type(value) ~= "table" then
                        return
                    end
                    -- Quick jobs finish before this fires, so they show nothing
                    client._user_progress = value.kind ~= "end" and value or nil
                    vim.defer_fn(function()
                        local now = client._user_progress
                        if now then
                            vim.notify(now.message or now.title or "working", vim.log.levels.INFO,
                                { id = "lsp_" .. client.name, title = client.name, timeout = 1500 })
                        end
                    end, 800)
                end,
            })
        end,
    },

    {
        "mason-org/mason.nvim",
        cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonEnsure" },
        config = function()
            require("mason").setup({ install_root_dir = vim.g.mason_root, PATH = "skip" })
            vim.api.nvim_create_user_command("MasonEnsure", function()
                local registry = require("mason-registry")
                registry.refresh(function()
                    for _, name in ipairs(tools) do
                        local ok, package = pcall(registry.get_package, name)
                        if ok and not package:is_installed() then
                            package:install()
                        end
                    end
                end)
            end, { desc = "Install every tool this config uses" })
        end,
    },

    {
        "folke/lazydev.nvim",
        ft = "lua",
        opts = { library = { { path = "snacks.nvim", words = { "Snacks" } } } },
    },

    {
        "stevearc/conform.nvim",
        event = "BufWritePre",
        cmd = "ConformInfo",
        opts = function()
            local prettier = { "prettierd", "prettier", stop_after_first = true }
            local by_ft = {
                c = { "clang_format" },
                cpp = { "clang_format" },
                python = { "ruff_organize_imports", "ruff_format" },
                lua = { "stylua" },
                sh = { "shfmt" },
                bash = { "shfmt" },
                sql = { "sql_formatter" },
            }
            for _, ft in ipairs({
                "javascript", "typescript", "javascriptreact", "typescriptreact",
                "html", "css", "json", "jsonc", "markdown", "yaml",
            }) do
                by_ft[ft] = prettier
            end
            local function has(ctx, names)
                return #vim.fs.find(names, { upward = true, path = ctx.dirname }) > 0
            end
            local prettier_files = {
                ".prettierrc", ".prettierrc.json", ".prettierrc.yml", ".prettierrc.yaml", ".prettierrc.js",
                ".prettierrc.cjs", ".prettierrc.mjs", ".prettierrc.toml", "prettier.config.js",
                "prettier.config.cjs", "prettier.config.mjs", ".editorconfig", "package.json",
            }
            return {
                formatters_by_ft = by_ft,
                formatters = {
                    -- 4 spaces, unless the project has its own style
                    clang_format = {
                        prepend_args = function(_, ctx)
                            return has(ctx, { ".clang-format", "_clang-format" }) and { "--style=file" }
                                or { "--style={BasedOnStyle: LLVM, IndentWidth: 4, AccessModifierOffset: -4}" }
                        end,
                    },
                    prettier = {
                        prepend_args = function(_, ctx)
                            return has(ctx, prettier_files) and {} or { "--tab-width=4" }
                        end,
                    },
                    prettierd = {
                        prepend_args = function(_, ctx)
                            return has(ctx, prettier_files) and {} or { "--tab-width=4" }
                        end,
                    },
                },
                format_on_save = function(buf)
                    if vim.g.format_on_save and not vim.b[buf].bigfile then
                        return { timeout_ms = 1000, lsp_format = "fallback" }
                    end
                end,
            }
        end,
    },
}
