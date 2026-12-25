return {
    {
        "zbirenbaum/copilot.lua",
        cmd = "Copilot",
        event = "InsertEnter",
        opts = {
            panel = { enabled = false },
            suggestion = {
                auto_trigger = true,
                debounce = 75,
                keymap = {
                    accept = false, -- <Tab>, see plugins/completion.lua
                    accept_word = "<M-w>",
                    accept_line = "<M-l>",
                    next = "<M-]>",
                    prev = "<M-[>",
                    dismiss = "<C-]>",
                },
            },
            filetypes = { ["*"] = true, help = false, snacks_picker_input = false, ["dap-repl"] = false },
            should_attach = function(buf)
                return vim.bo[buf].buflisted and vim.bo[buf].buftype == "" and not vim.b[buf].bigfile
            end,
        },
    },
    {
        "coder/claudecode.nvim",
        dependencies = { "folke/snacks.nvim" },
        cmd = { "ClaudeCode", "ClaudeCodeSend", "ClaudeCodeAdd" },
        keys = {
            { "<leader>aa", "<cmd>ClaudeCode<cr>", desc = "Open or close Claude Code" },
            { "<leader>af", "<cmd>ClaudeCodeFocus<cr>", desc = "Focus Claude Code" },
            { "<leader>ac", "<cmd>ClaudeCode --continue<cr>", desc = "Continue last conversation" },
            { "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", desc = "Send this file" },
            { "<leader>as", "<cmd>ClaudeCodeSend<cr>", mode = "x", desc = "Send selection" },
            { "<leader>ay", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Accept proposed edit" },
            { "<leader>an", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Reject proposed edit" },
        },
        opts = { terminal = { split_side = "right", split_width_percentage = 0.4, provider = "snacks" } },
    },
}
