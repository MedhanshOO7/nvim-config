return {
    {
        "lewis6991/gitsigns.nvim",
        event = "BufReadPost",
        opts = {
            on_attach = function(buf)
                local gs = require("gitsigns")
                local function map(mode, lhs, rhs, desc)
                    vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
                end
                map("n", "]h", function() gs.nav_hunk("next") end, "Next change")
                map("n", "[h", function() gs.nav_hunk("prev") end, "Previous change")
                map("n", "<leader>gs", gs.stage_hunk, "Stage or unstage change")
                map("n", "<leader>gr", gs.reset_hunk, "Discard change")
                map("x", "<leader>gs", function() gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "Stage selection")
                map("x", "<leader>gr", function() gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") }) end, "Discard selection")
                map("n", "<leader>gp", gs.preview_hunk, "Preview change")
                map("n", "<leader>gb", function() gs.blame_line({ full = true }) end, "Blame line")
            end,
        },
    },
    {
        "NeogitOrg/neogit",
        dependencies = { "nvim-lua/plenary.nvim" },
        cmd = "Neogit",
        keys = {
            { "<leader>gg", "<cmd>Neogit<cr>", desc = "Git status" },
            { "<leader>gc", "<cmd>Neogit commit<cr>", desc = "Commit" },
        },
        opts = { integrations = { diffview = true, snacks = true }, graph_style = "unicode" },
    },
    {
        "sindrets/diffview.nvim",
        cmd = { "DiffviewOpen", "DiffviewFileHistory" },
        keys = {
            { "<leader>gd", "<cmd>DiffviewOpen<cr>", desc = "Diff and merge conflicts" },
            { "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", desc = "File history" },
            { "<leader>gq", "<cmd>DiffviewClose<cr>", desc = "Close diff" },
        },
        opts = { enhanced_diff_hl = true },
    },
}
