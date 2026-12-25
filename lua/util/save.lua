-- <C-s>: format once, then write.
return function()
    local buf = vim.api.nvim_get_current_buf()
    if vim.bo[buf].buftype == "acwrite" then
        return vim.cmd("silent write")
    end
    if vim.bo[buf].buftype ~= "" or vim.bo[buf].readonly or not vim.bo[buf].modifiable then
        return vim.notify("This buffer cannot be saved", vim.log.levels.WARN)
    end
    if vim.api.nvim_buf_get_name(buf) == "" then
        return vim.ui.input({ prompt = "Save as: ", completion = "file" }, function(name)
            if name and name ~= "" then
                vim.cmd.write(vim.fn.fnameescape(name))
            end
        end)
    end
    if not vim.g.format_on_save then -- otherwise conform formats during the write
        pcall(function()
            require("conform").format({ bufnr = buf, timeout_ms = 1000, lsp_format = "fallback" })
        end)
    end
    local ok, err = pcall(vim.cmd, "silent write")
    if not ok then
        vim.notify("Save failed: " .. err, vim.log.levels.ERROR)
    end
end
