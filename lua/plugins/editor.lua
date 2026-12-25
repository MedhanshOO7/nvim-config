return {
    -- <C-h/j/k/l> moves across splits, tmux panes and herdr panes
    {
        "smart-splits-nvim/smart-splits.nvim",
        event = "VeryLazy", -- must load early: it tells tmux that this pane is Neovim
        dependencies = { "smart-splits-nvim/backend-tmux", "adriankarlen/smart-splits-backend-herdr" },
        keys = {
            { "<C-h>", function() require("smart-splits").move_cursor_left() end, desc = "Go to left split" },
            { "<C-j>", function() require("smart-splits").move_cursor_down() end, desc = "Go to lower split" },
            { "<C-k>", function() require("smart-splits").move_cursor_up() end, desc = "Go to upper split" },
            { "<C-l>", function() require("smart-splits").move_cursor_right() end, desc = "Go to right split" },
            { "<A-h>", function() require("smart-splits").resize_left() end, desc = "Resize left" },
            { "<A-j>", function() require("smart-splits").resize_down() end, desc = "Resize down" },
            { "<A-k>", function() require("smart-splits").resize_up() end, desc = "Resize up" },
            { "<A-l>", function() require("smart-splits").resize_right() end, desc = "Resize right" },
        },
        opts = function()
            local backend
            if (vim.env.HERDR_ENV or "") ~= "" then
                backend = "smart-splits-backend-herdr"
            elseif vim.env.TMUX then
                backend = "smart-splits-backend-tmux"
            end
            return { mux = { backend = backend } }
        end,
    },

    {
        "folke/flash.nvim",
        keys = {
            { "s", function() require("flash").jump() end, mode = { "n", "x", "o" }, desc = "Jump to text" },
            { "S", function() require("flash").treesitter() end, mode = { "n", "o" }, desc = "Select syntax node" },
        },
        opts = { modes = { search = { enabled = false }, char = { enabled = false } } },
    },

    {
        "ThePrimeagen/harpoon",
        branch = "harpoon2",
        dependencies = { "nvim-lua/plenary.nvim" },
        keys = function()
            local keys = {
                { "<leader>ba", function() require("harpoon"):list():add() end, desc = "Pin this file" },
                { "<leader>bm", function()
                    local harpoon = require("harpoon")
                    harpoon.ui:toggle_quick_menu(harpoon:list())
                end, desc = "Pinned files" },
            }
            for i = 1, 4 do
                keys[#keys + 1] = {
                    "<leader>" .. i, function() require("harpoon"):list():select(i) end, desc = "Pinned file " .. i,
                }
            end
            return keys
        end,
        config = function()
            require("harpoon"):setup()
        end,
    },

    { "kylechui/nvim-surround", version = "*", event = "VeryLazy", opts = {} },

    {
        "MagicDuck/grug-far.nvim",
        cmd = "GrugFar",
        keys = {
            { "<leader>fR", function() require("grug-far").open() end, desc = "Replace in project" },
            { "<leader>fR", function() require("grug-far").with_visual_selection() end, mode = "x", desc = "Replace selection" },
        },
        opts = {},
    },

    {
        "okuuva/auto-save.nvim",
        event = { "InsertLeave", "TextChanged" },
        opts = {
            debounce_delay = 1500,
            condition = function(buf)
                local name = vim.api.nvim_buf_get_name(buf)
                return vim.g.autosave ~= false
                    and vim.bo[buf].buftype == ""
                    and vim.bo[buf].modifiable
                    and not vim.bo[buf].readonly
                    and name ~= ""
                    and not name:match("^/tmp/")
                    and vim.bo[buf].filetype ~= "gitcommit"
            end,
        },
    },

    {
        "folke/persistence.nvim",
        event = "BufReadPre",
        keys = {
            { "<leader>wr", function() require("persistence").load() end, desc = "Restore session" },
            { "<leader>wl", function() require("persistence").select() end, desc = "List sessions" },
        },
        opts = {},
    },
}
