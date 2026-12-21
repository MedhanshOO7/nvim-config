return {
    "barrett-ruth/live-server.nvim",
    -- Load for all supported web filetypes so the plugin (and its VimLeavePre
    -- cleanup autocmd) is available whenever a web buffer is opened.
    ft = {
        "html",
        "php",
        "css",
        "javascript",
        "typescript",
        "javascriptreact",
        "typescriptreact",
        "vue",
        "svelte",
    },
    cmd = { "LiveServerStart", "LiveServerStop", "LiveServerToggle" },
    init = function()
        -- live-server.nvim v0.2+: configured via vim.g.live_server global.
        -- The page opens through vim.ui.open (system default browser).
        vim.g.live_server = vim.g.live_server or { port = 5500 }

        -- Master switch for automatic server dispatch.
        -- Set to false to disable auto-start while keeping keybindings.
        if vim.g.dev_server_auto == nil then
            vim.g.dev_server_auto = false
        end
    end,
    config = function()
        -- ── Auto-dispatch ──────────────────────────────────────────────────
        -- Filetypes that should trigger project detection.
        local web_fts = {
            html             = true,
            php              = true,
            css              = true,
            javascript       = true,
            typescript       = true,
            javascriptreact  = true,
            typescriptreact  = true,
            vue              = true,
            svelte           = true,
        }

        vim.api.nvim_create_autocmd("BufEnter", {
            group = vim.api.nvim_create_augroup("DevServerAutoDispatch", { clear = true }),
            desc  = "DevServer: auto-start appropriate server on web file open",
            callback = function(ev)
                if vim.g.dev_server_auto == false then return end
                local ft = vim.bo[ev.buf].filetype
                if not web_fts[ft] then return end

                -- Defer so the buffer is fully settled before we inspect it.
                vim.schedule(function()
                    if not vim.api.nvim_buf_is_valid(ev.buf) then return end
                    require("utils.dev_server").start(ev.buf, { quiet = true })
                end)
            end,
        })
    end,
    keys = {
        {
            "<leader>lv",
            function()
                require("utils.dev_server").start()
            end,
            desc = "Start the current project's dev server",
        },
        {
            "<leader>lV",
            function()
                require("utils.dev_server").stop_current()
            end,
            desc = "Stop the current project's dev server",
        },
    },
}
