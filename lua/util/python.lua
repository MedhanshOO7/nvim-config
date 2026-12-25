-- Which Python interpreter belongs to a project.
local M = {}
local chosen = {}

local function interpreter(venv)
    local python = venv and venv ~= "" and venv .. "/bin/python"
    return python and vim.fn.executable(python) == 1 and python or nil
end

local function directory()
    local file = vim.api.nvim_buf_get_name(0)
    return file ~= "" and vim.bo.buftype == "" and vim.fs.dirname(file) or vim.fn.getcwd()
end

function M.root(dir)
    return vim.fs.normalize(vim.fs.root(dir, { "pyproject.toml", "requirements.txt", ".venv", ".git" }) or dir)
end

--- The environment picked for this project, then the nearest .venv, then $VIRTUAL_ENV
function M.find(dir)
    dir = dir or directory()
    local python = interpreter(chosen[M.root(dir)])
    if python then
        return python
    end
    for _, venv in ipairs(vim.fs.find({ ".venv", "venv" }, {
        upward = true, path = dir, type = "directory", follow = true, limit = math.huge,
    })) do
        python = interpreter(venv)
        if python then
            return python
        end
    end
    return interpreter(vim.env.VIRTUAL_ENV)
end

--- Choose an environment for the current project
function M.pick()
    local root, venvs = M.root(directory()), {}
    for _, pattern in ipairs({ root .. "/*/pyvenv.cfg", root .. "/.*/pyvenv.cfg", "~/.venvs/*/pyvenv.cfg" }) do
        for _, cfg in ipairs(vim.fn.glob(vim.fn.expand(pattern), true, true)) do
            venvs[#venvs + 1] = vim.fs.dirname(cfg)
        end
    end
    if #venvs == 0 then
        return vim.notify("No virtual environments found. Create one with `uv venv`.", vim.log.levels.WARN)
    end
    vim.ui.select(venvs, { prompt = "Python environment" }, function(venv)
        if venv then
            chosen[root] = venv
            for _, client in ipairs(vim.lsp.get_clients()) do
                if client.name == "ty" or client.name == "basedpyright" then
                    vim.cmd("lsp restart " .. client.name)
                end
            end
            vim.notify("Using " .. vim.fn.fnamemodify(venv, ":~"))
        end
    end)
end

return M
