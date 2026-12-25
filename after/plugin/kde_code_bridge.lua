-- KDE Connect bridge, installed outside the plugin manager
local path = vim.fn.expand("~/.local/share/nvim/site/pack/kde-code-bridge/start/kde-code-bridge")
if vim.uv.fs_stat(path) then
    vim.api.nvim_create_autocmd("User", {
        pattern = "VeryLazy",
        once = true,
        callback = function()
            vim.opt.runtimepath:append(path)
            local ok, bridge = pcall(require, "kde_code_bridge")
            if ok then
                bridge.setup({ device_id = "679e4df0ed4f4b78955678d331b341da" })
            end
        end,
    })
end
