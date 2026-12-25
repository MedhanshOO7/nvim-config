local M = {}

-- Environments picked with :VenvSelect, keyed by the project they were picked for
local selected = {}

function M.interpreter(venv)
    if not venv or venv == "" then return end
    local relative = vim.fn.has("win32") == 1 and "Scripts/python.exe" or "bin/python"
    local python = vim.fs.joinpath(venv, relative)
    if vim.fn.executable(python) == 1 then
        return python
    end
end

local function buffer_directory()
    local file = vim.api.nvim_buf_get_name(0)
    return file ~= "" and vim.bo.buftype == "" and vim.fs.dirname(file) or vim.fn.getcwd()
end

function M.root(directory)
    return vim.fs.normalize(vim.fs.root(directory, {
        "pyproject.toml",
        "requirements.txt",
        "Pipfile",
        ".venv",
        ".git",
    }) or directory)
end

--- Remember an explicitly selected environment for the current project only
function M.select(venv)
    selected[M.root(buffer_directory())] = venv
end

--- Interpreter for a directory: the environment selected for that project, then
--- the nearest .venv, then whatever is active. The active one comes last because
--- $VIRTUAL_ENV is global and may belong to another project.
function M.for_project(directory)
    local python = M.interpreter(selected[M.root(directory)])
    if python then return python end
    for _, path in ipairs(vim.fs.find({ ".venv", "venv" }, {
        upward = true,
        path = directory,
        type = "directory",
        limit = math.huge,
    })) do
        python = M.interpreter(path)
        if python then return python end
    end
    return M.interpreter(vim.env.VIRTUAL_ENV)
end

function M.for_buffer()
    return M.for_project(buffer_directory())
end

--- basedpyright does not notice newly installed packages by itself
function M.refresh_lsp()
    if #vim.lsp.get_clients({ name = "basedpyright" }) > 0 then
        vim.cmd(vim.fn.exists(":lsp") == 2 and "lsp restart basedpyright" or "LspRestart basedpyright")
    end
end

return M
