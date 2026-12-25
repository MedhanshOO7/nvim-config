local function copilot_visible()
    local ok, suggestion = pcall(function()
        return package.loaded["copilot.suggestion"]
    end)
    return ok and suggestion and suggestion.is_visible() and suggestion
end

-- ty describes a function with several versions as "Overload[(a) -> x, (b) -> y]".
-- Returns the first version and how many others there are.
local function first_version(text)
    local body = type(text) == "string" and text:match("^Overload%[(.*)%]$")
    if not body then
        return text, 0
    end
    local depth, quote, first, others = 0, nil, nil, 0
    local i = 1
    while i <= #body do
        local c = body:sub(i, i)
        if quote then
            if c == "\\" then
                i = i + 1
            elseif c == quote then
                quote = nil
            end
        elseif c == '"' or c == "'" then
            quote = c
        elseif c:find("[%(%[{]") then
            depth = depth + 1
        elseif c:find("[%)%]}]") then
            depth = depth - 1
        elseif c == "," and depth == 0 then
            first = first or body:sub(1, i - 1)
            others = others + 1
        end
        i = i + 1
    end
    return first or body, others
end

return {
    {
        "saghen/blink.cmp",
        version = "1.*",
        event = { "InsertEnter", "CmdlineEnter" },
        dependencies = {
            {
                "L3MON4D3/LuaSnip",
                build = "make install_jsregexp",
                dependencies = { "rafamadriz/friendly-snippets" },
                config = function()
                    require("luasnip").setup({ delete_check_events = "TextChanged" })
                    require("luasnip.loaders.from_vscode").lazy_load()
                    require("luasnip.loaders.from_lua").lazy_load({ paths = { vim.fn.stdpath("config") .. "/lua/snippets" } })
                end,
            },
        },
        opts = {
            snippets = { preset = "luasnip" },
            keymap = {
                preset = "none",
                ["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
                ["<C-e>"] = { "cancel", "fallback" },
                ["<CR>"] = { "accept", "fallback" }, -- only accepts an item you selected
                -- Tab: selected item, then Copilot, then snippet field, then top item
                ["<Tab>"] = {
                    function(cmp)
                        if cmp.is_menu_visible() and cmp.get_selected_item() then
                            return cmp.accept()
                        end
                        local copilot = copilot_visible()
                        if copilot then
                            copilot.accept()
                            return true
                        end
                        if cmp.snippet_active({ direction = 1 }) then
                            return cmp.snippet_forward()
                        end
                        if cmp.is_menu_visible() then
                            return cmp.select_and_accept()
                        end
                    end,
                    "fallback",
                },
                ["<S-Tab>"] = { "snippet_backward", "select_prev", "fallback" },
                ["<C-Right>"] = {
                    function()
                        local copilot = copilot_visible()
                        if copilot then
                            copilot.accept_word()
                            return true
                        end
                    end,
                    "fallback_to_mappings",
                },
                ["<C-n>"] = { "select_next", "fallback_to_mappings" },
                ["<C-p>"] = { "select_prev", "fallback_to_mappings" },
                ["<Down>"] = { "select_next", "fallback" },
                ["<Up>"] = { "select_prev", "fallback" },
                ["<C-b>"] = { "scroll_documentation_up", "fallback" },
                ["<C-f>"] = { "scroll_documentation_down", "fallback" },
                ["<C-k>"] = { "show_signature", "hide_signature", "fallback" },
            },
            sources = {
                default = { "lsp", "path", "snippets", "buffer" },
                per_filetype = {
                    lua = { inherit_defaults = true, "lazydev" },
                    sql = { "dadbod", "lsp", "buffer" },
                    mysql = { "dadbod", "lsp", "buffer" },
                },
                providers = {
                    -- Snippets rank below real code, so `print` beats `pprint~`
                    snippets = {
                        score_offset = -5,
                        should_show_items = function(ctx)
                            local before = ctx.line:sub(1, ctx.bounds.start_col - 1)
                            return not (before:match("[%.>:]$") or before:match("^%s*from%s") or before:match("^%s*import%s"))
                        end,
                    },
                    lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
                    dadbod = { name = "Dadbod", module = "vim_dadbod_completion.blink" },
                },
            },
            fuzzy = {
                implementation = "prefer_rust_with_warning",
                sorts = { "exact", "score", "sort_text" }, -- a full match always comes first
            },
            completion = {
                list = { selection = { preselect = false, auto_insert = false } },
                menu = {
                    max_height = 10,
                    draw = {
                        components = {
                            label_description = {
                                width = { max = 24 },
                                text = function(ctx)
                                    return (first_version(ctx.label_description))
                                end,
                            },
                        },
                        columns = { { "kind_icon" }, { "label", "label_description", gap = 1 }, { "kind" } },
                    },
                },
                documentation = {
                    auto_show = true,
                    auto_show_delay_ms = 300,
                    draw = function(opts)
                        local detail, others = first_version(opts.item.detail)
                        if others > 0 then
                            detail = ("%s\n# +%d more version%s"):format(detail, others, others > 1 and "s" or "")
                        end
                        opts.default_implementation({ detail = detail })
                    end,
                },
                ghost_text = { enabled = false }, -- Copilot is the only inline preview
            },
            signature = { enabled = true, window = { show_documentation = false, max_width = 80 } },
            cmdline = { completion = { menu = { auto_show = true } } },
        },
        config = function(_, opts)
            require("blink.cmp").setup(opts)
            -- Functions like np.sort have many versions and blink lists them all.
            -- Show only the one the server marks active (ty always marks the first).
            -- <leader>ck shows the others: <C-s> there steps through them.
            local window = require("blink.cmp.signature.window")
            window.win.config.linebreak = true -- wrap between words
            require("blink.cmp.completion.windows.documentation").win.config.linebreak = true
            local open = window.open_with_signature_help
            window.open_with_signature_help = function(context, help)
                local active = help and help.signatures[(help.activeSignature or 0) + 1]
                if active then
                    help = vim.tbl_extend("force", help, { signatures = { active }, activeSignature = 0 })
                end
                return open(context, help)
            end
        end,
    },

    {
        "windwp/nvim-autopairs",
        event = "InsertEnter",
        config = function()
            local autopairs = require("nvim-autopairs")
            autopairs.setup({
                check_ts = true,
                enable_check_bracket_line = false,
                disable_filetype = { "grug-far", "snacks_picker_input" },
            })
            -- Typing the closing """ steps over the inserted one
            for _, quote in ipairs({ '"', "'" }) do
                local function closing(opts)
                    if vim.bo[opts.bufnr].filetype ~= "python" or opts.char ~= quote then
                        return false
                    end
                    local before = opts.line:sub(1, opts.col - 1):match(quote .. "*$")
                    local after = opts.line:sub(opts.col):match("^" .. quote .. "*")
                    return #after > 0 and #before + #after == 3
                end
                for _, rule in ipairs(autopairs.get_rules(quote)) do
                    table.insert(rule.move_cond, 1, function(opts)
                        if closing(opts) then return true end
                    end)
                end
                for _, rule in ipairs(autopairs.get_rules(quote:rep(3))) do
                    table.insert(rule.pair_cond, 1, function(opts)
                        if closing(opts) then return false end
                    end)
                end
            end
        end,
    },
}
