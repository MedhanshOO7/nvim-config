-- Tabline. Per-style colours and keymaps live in lua/ui/tabline.
return {
    "romgrk/barbar.nvim",
    event = "VeryLazy",
    dependencies = {
        "nvim-tree/nvim-web-devicons",
    },
    init = function()
        vim.g.barbar_auto_setup = false
    end,
    config = function()
        require("ui.tabline").setup()
    end,
}
