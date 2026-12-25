-- Run the current file or selection in a terminal split.
local M = {}
local terminal, last

local function quote(text)
    return vim.fn.shellescape(text)
end

--- Where a single C/C++ file is compiled to. The debugger uses the same path.
function M.binary(path)
    local dir = vim.fn.stdpath("cache") .. "/run"
    vim.fn.mkdir(dir, "p")
    return ("%s/%s-%s"):format(dir, vim.fn.fnamemodify(path, ":t:r"), vim.fn.sha256(path):sub(1, 8))
end

function M.compile_args(path, ft, source_dir)
    local compiler = ft == "c" and { "gcc", "-std=c17" } or { "g++", "-std=c++20" }
    return vim.list_extend(compiler, {
        "-Wall", "-Wextra", "-g", "-I" .. source_dir, path, "-o", M.binary(path), "-lm", "-pthread",
    })
end

local function command(path, ft, dir)
    if ft == "c" or ft == "cpp" then
        local args = vim.tbl_map(quote, M.compile_args(path, ft, dir))
        return table.concat(args, " ") .. " && " .. quote(M.binary(path))
    end
    local runners = {
        python = function() return quote(require("util.python").find(dir) or "python3") .. " -u" end,
        javascript = "node", typescript = "deno run", lua = "nvim -l", sh = "bash", bash = "bash",
        zsh = "zsh", html = "xdg-open",
    }
    local runner = runners[ft]
    if type(runner) == "function" then
        runner = runner()
    end
    return runner and runner .. " " .. quote(path)
end

function M.terminal(cmd, cwd, title)
    last = { cmd, cwd, title }
    M.close()
    terminal = Snacks.terminal.open(cmd, {
        cwd = cwd,
        auto_close = false,
        auto_insert = false,
        start_insert = true,
        win = { position = "bottom", height = 0.35, wo = { winbar = " " .. (title or "Run"):gsub("%%", "%%%%") } },
    })
    local this = terminal
    vim.api.nvim_create_autocmd("TermClose", {
        buffer = this.buf,
        once = true,
        callback = function()
            local code = vim.v.event.status
            vim.schedule(function()
                if terminal ~= this then
                    return
                end
                if vim.api.nvim_get_current_buf() == this.buf then
                    vim.cmd.stopinsert()
                end
                vim.notify(code == 0 and "Finished" or "Failed (exit " .. code .. ")",
                    code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR, { title = "Run", id = "run" })
            end)
        end,
    })
end

function M.close()
    if terminal then
        pcall(terminal.close, terminal, { buf = true })
        terminal = nil
    end
end

function M.again()
    if last then
        M.terminal(last[1], last[2], last[3])
    else
        M.file()
    end
end

function M.file(args)
    local path, ft = vim.api.nvim_buf_get_name(0), vim.bo.filetype
    if path == "" then
        return vim.notify("Save the file first", vim.log.levels.WARN)
    end
    if ft == "sql" or ft == "mysql" then
        return require("util.dadbod").run_sql("n")
    end
    local dir = vim.fs.dirname(path)
    local cmd = command(path, ft, dir)
    if not cmd then
        return vim.notify("Don't know how to run " .. ft, vim.log.levels.WARN)
    end
    vim.cmd("silent update")
    M.terminal(cmd .. (args and " " .. args or ""), dir, vim.fs.basename(path))
end

function M.file_with_args()
    vim.ui.input({ prompt = "Arguments: " }, function(args)
        if args then
            M.file(args)
        end
    end)
end

function M.selection()
    local mode, ft = vim.api.nvim_get_mode().mode, vim.bo.filetype
    if ft == "sql" or ft == "mysql" then
        return require("util.dadbod").run_sql(mode)
    end
    local ext = ({ python = "py", c = "c", cpp = "cpp", javascript = "js", typescript = "ts", lua = "lua", sh = "sh" })[ft]
    if not ext then
        return vim.notify("Can't run a selection of " .. ft, vim.log.levels.WARN)
    end
    local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = mode })
    if ft == "python" then
        -- Allow running an indented block on its own
        local indent = math.huge
        for _, line in ipairs(lines) do
            if line:find("%S") then
                indent = math.min(indent, #line:match("^%s*"))
            end
        end
        lines = vim.tbl_map(function(line) return line:sub(indent + 1) end, lines)
    end
    local dir = vim.api.nvim_buf_get_name(0) ~= "" and vim.fn.expand("%:p:h") or vim.fn.getcwd()
    local path = vim.fn.tempname() .. "." .. ext
    vim.fn.writefile(lines, path)
    M.terminal(command(path, ft, dir), dir, "Selection")
end

return M
