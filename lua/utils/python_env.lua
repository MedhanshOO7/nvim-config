local M = {}

function M.interpreter(venv)
    if not venv or venv == "" then return end
    local relative = vim.fn.has("win32") == 1 and "Scripts/python.exe" or "bin/python"
    local python = vim.fs.joinpath(venv, relative)
    if vim.fn.executable(python) == 1 then
        return python
    end
end

function M.for_project(directory)
    local active = M.interpreter(vim.env.VIRTUAL_ENV)
    if active then return active end
    for _, path in ipairs(vim.fs.find({ ".venv", "venv" }, {
        upward = true,
        path = directory,
        type = "directory",
        limit = math.huge,
    })) do
        local python = M.interpreter(path)
        if python then return python end
    end
end

return M
