local group = vim.api.nvim_create_augroup("user_config", { clear = true })
local function on(event, opts)
    opts.group = group
    vim.api.nvim_create_autocmd(event, opts)
end

-- Prose: wrap and spell-check
on("FileType", {
    pattern = { "markdown", "text", "gitcommit" },
    callback = function()
        vim.opt_local.wrap = true
        vim.opt_local.linebreak = true
        vim.opt_local.spell = true
        vim.opt_local.conceallevel = 2
    end,
})

-- Code: ruler at 100 columns, and no comment leader on new lines
on("FileType", {
    callback = function(event)
        if event.match == "markdown" then
            -- Continue lists on <CR> and o
            vim.opt_local.comments = { "b:- [ ]", "b:-", "b:*", "b:+", "n:>" }
            vim.opt_local.formatoptions:append("ro")
            return
        end
        vim.opt_local.formatoptions:remove({ "c", "r", "o" })
        local code = { "c", "cpp", "python", "javascript", "typescript", "javascriptreact", "typescriptreact", "lua" }
        if vim.list_contains(code, event.match) then
            vim.opt_local.colorcolumn = "100"
        end
    end,
})

-- q closes utility windows
on("FileType", {
    pattern = { "qf", "help", "checkhealth", "neotest-output", "neotest-output-panel", "dap-float", "git" },
    callback = function(event)
        vim.bo[event.buf].buflisted = false
        vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = event.buf, silent = true, desc = "Close window" })
    end,
})

on("TextYankPost", {
    callback = function()
        vim.hl.hl_op({ timeout = 150 })
    end,
})

-- Reopen files at the last cursor position
on("BufReadPost", {
    callback = function(event)
        if vim.bo[event.buf].filetype == "gitcommit" then
            return
        end
        local mark = vim.api.nvim_buf_get_mark(event.buf, '"')
        if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(event.buf) then
            pcall(vim.api.nvim_win_set_cursor, 0, mark)
        end
    end,
})

-- Keep splits balanced when the terminal is resized
on("VimResized", {
    callback = function()
        local tab = vim.fn.tabpagenr()
        vim.cmd("tabdo wincmd =")
        vim.cmd("tabnext " .. tab)
    end,
})

-- `:w new/dir/file` creates missing directories
on("BufWritePre", {
    callback = function(event)
        if not event.match:match("^%w%w+:[\\/][\\/]") then
            vim.fn.mkdir(vim.fn.fnamemodify(event.match, ":p:h"), "p")
        end
    end,
})

-- Reset kitty's colours on exit
on("VimLeave", {
    callback = function()
        if #vim.api.nvim_list_uis() > 0 then
            io.stdout:write("\27]111\27\\\27]110\27\\\27]112\27\\")
        end
    end,
})

-- Mermaid's mmdc needs a headless browser; use the one Playwright installed
on("FileType", {
    pattern = "markdown",
    once = true,
    callback = function()
        if not vim.env.PUPPETEER_EXECUTABLE_PATH then
            local found = vim.fn.glob("~/.cache/ms-playwright/chromium_headless_shell-*/*/*headless*shell", true, true)
            vim.env.PUPPETEER_EXECUTABLE_PATH = found[#found]
        end
    end,
})
