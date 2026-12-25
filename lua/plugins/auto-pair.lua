return {
    "windwp/nvim-autopairs",
    event = { "InsertEnter" },
    config = function()
        local autopairs = require("nvim-autopairs")

        autopairs.setup({
            check_ts = true,
            enable_check_bracket_line = false,
            disable_filetype = { "TelescopePrompt", "grug-far", "snacks_picker_input" },
            fast_wrap = {},
            ts_config = {
                lua = { "string" },
                java = false,
            },
        })

        -- Typing the closing """ steps over the auto-inserted one; the default
        -- rules insert extra quotes instead.
        for _, quote in ipairs({ '"', "'" }) do
            local function closing_triple(opts)
                if vim.bo[opts.bufnr].filetype ~= "python" or opts.char ~= quote then
                    return false
                end
                local before = opts.line:sub(1, opts.col - 1):match(quote .. "*$")
                local after = opts.line:sub(opts.col):match("^" .. quote .. "*")
                return #after > 0 and #before + #after == 3
            end
            for _, rule in ipairs(autopairs.get_rules(quote)) do
                table.insert(rule.move_cond, 1, function(opts)
                    if closing_triple(opts) then return true end
                end)
            end
            for _, rule in ipairs(autopairs.get_rules(quote:rep(3))) do
                table.insert(rule.pair_cond, 1, function(opts)
                    if closing_triple(opts) then return false end
                end)
            end
        end
    end,
}
