-- Notebook helpers on top of Molten: a kernel per project venv, and
-- running `# %%` cells.
local M = {}

local function notify(message, level)
    vim.notify(message, level or vim.log.levels.INFO, { title = "Notebook" })
end

-- Kernel name for a venv: readable, and unique per project path
local function kernel_identity(python)
    local venv = vim.fn.fnamemodify(python, ":h:h")
    local project = vim.fn.fnamemodify(venv, ":h:t")
    local slug = project:lower():gsub("[^%w_.-]", "-")
    return slug .. "-" .. vim.fn.sha256(venv):sub(1, 6), "Python (" .. project .. ")"
end

local function run(command)
    local result = vim.system(command, { text = true }):wait()
    return result.code == 0, vim.trim((result.stderr or "") .. (result.stdout or ""))
end

local function ensure_ipykernel(python)
    if run({ python, "-c", "import ipykernel" }) then
        return true
    end

    if vim.fn.confirm("ipykernel is missing from " .. python .. ". Install it?", "&Yes\n&No", 1) ~= 1 then
        return false
    end

    local install = vim.fn.executable("uv") == 1 and { "uv", "pip", "install", "--python", python, "ipykernel" }
        or { python, "-m", "pip", "install", "ipykernel" }
    local ok, output = run(install)
    if not ok then
        notify("Could not install ipykernel:\n" .. output, vim.log.levels.ERROR)
    end
    return ok
end

--- Start a Molten kernel that uses the current project's virtualenv
function M.init_project_kernel()
    local file = vim.api.nvim_buf_get_name(0)
    local directory = file ~= "" and vim.fs.dirname(file) or vim.fn.getcwd()
    local python = require("utils.python_env").for_project(directory)

    if not python then
        notify("No .venv found for this project. Create one with <leader>Pm or `uv venv`.", vim.log.levels.WARN)
        return false
    end

    if not ensure_ipykernel(python) then
        return false
    end

    local name, display = kernel_identity(python)
    local ok, output = run({ python, "-m", "ipykernel", "install", "--user", "--name", name, "--display-name", display })
    if not ok then
        notify("Could not register the kernel:\n" .. output, vim.log.levels.ERROR)
        return false
    end

    vim.cmd("MoltenInit " .. name)
    return true
end

--- Run the `# %%` cell under the cursor and move to the next one
function M.run_cell()
    if vim.fn.MoltenStatusLineKernels(true) == "" then
        local buffer = vim.api.nvim_get_current_buf()
        local waiting = vim.api.nvim_create_autocmd("User", {
            pattern = "MoltenKernelReady",
            once = true,
            callback = vim.schedule_wrap(function()
                -- Code sent before the kernel is ready gets lost
                if vim.api.nvim_get_current_buf() == buffer then
                    M.run_cell()
                end
            end),
        })
        if not M.init_project_kernel() then
            pcall(vim.api.nvim_del_autocmd, waiting)
        end
        return
    end

    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local cursor = vim.api.nvim_win_get_cursor(0)[1]
    local first, next_marker = 1, nil

    for number, line in ipairs(lines) do
        if line:match("^# %%%%") then
            if number <= cursor then
                first = number
            else
                next_marker = number
                break
            end
        end
    end

    local marker = lines[first] or ""
    local last = next_marker and next_marker - 1 or #lines
    if marker:match("^# %%%%") then
        first = first + 1
    end

    while last >= first and vim.trim(lines[last]) == "" do
        last = last - 1
    end

    if last >= first and not marker:match("%[markdown%]") then
        vim.fn.MoltenEvaluateRange(first, last)
    end

    if next_marker then
        vim.api.nvim_win_set_cursor(0, { math.min(next_marker + 1, #lines), 0 })
    end
end

return M
