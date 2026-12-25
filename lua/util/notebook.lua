-- Notebooks: .ipynb files open as `# %%` Python scripts paired by jupytext,
-- and cells run in a Jupyter kernel through Molten. Nothing here blocks the editor.
local M = {}
local bin = vim.fn.expand("~/.venvs/neovim/bin/")

local function notify(message, level)
    vim.notify(message, level or vim.log.levels.INFO, { title = "Notebook" })
end

-- ── Pairing .ipynb and .py ───────────────────────────────────────────

local running, queued = {}, {}

--- Sync a pair in the background. Saves made meanwhile are merged into one more run.
local function sync(path, args, done)
    if running[path] then
        queued[path] = { args, done }
        return
    end
    local command = vim.list_extend({ bin .. "jupytext" }, args)
    command[#command + 1] = path
    local ok, process = pcall(vim.system, command, { text = true }, vim.schedule_wrap(function(result)
        running[path] = nil
        if result.code ~= 0 then
            notify("jupytext failed:\n" .. (result.stderr or ""), vim.log.levels.ERROR)
        elseif done then
            done()
        end
        local next_run = queued[path]
        if next_run then
            queued[path] = nil
            sync(path, next_run[1], next_run[2])
        end
    end))
    if ok then
        running[path] = process
    else
        notify("jupytext is missing from ~/.venvs/neovim", vim.log.levels.ERROR)
    end
end

local empty = [[{"cells":[{"cell_type":"code","execution_count":null,"id":"first","metadata":{},"outputs":[],"source":[]}],]]
    .. [["metadata":{"kernelspec":{"display_name":"Python 3","language":"python","name":"python3"},]]
    .. [["language_info":{"name":"python"}},"nbformat":4,"nbformat_minor":5}]]

function M.open(buf, path)
    -- Never pair a notebook with an unrelated script of the same name: syncing would overwrite one of them
    local existing = io.open((path:gsub("%.ipynb$", ".py")), "r")
    if existing then
        local header = existing:read(2000) or ""
        existing:close()
        if not header:find("formats: ipynb,py:percent", 1, true) then
            return notify("A different " .. vim.fs.basename(path):gsub("%.ipynb$", ".py")
                .. " already exists, so this notebook opened as raw JSON. Rename one of them.", vim.log.levels.WARN)
        end
    end
    local stat = vim.uv.fs_stat(path)
    if not stat or stat.size == 0 then
        vim.fn.writefile({ empty }, path)
    end
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "Opening notebook…" })
    sync(path, { "--set-formats", "ipynb,py:percent", "--sync" }, function()
        local script = path:gsub("%.ipynb$", ".py")
        for _, win in ipairs(vim.fn.win_findbuf(buf)) do
            vim.api.nvim_win_call(win, function()
                vim.cmd("keepalt edit " .. vim.fn.fnameescape(script))
            end)
        end
    end)
end

--- Copy a saved script back into its notebook
function M.saved(buf, path)
    local notebook = path:gsub("%.py$", ".ipynb")
    if vim.fn.filereadable(notebook) == 0 then
        return
    end
    local header = table.concat(vim.api.nvim_buf_get_lines(buf, 0, 20, false), "\n")
    if header:find("formats: ipynb,py:percent", 1, true) then
        sync(path, { "--sync" })
    end
end

--- Let a sync finish before Neovim exits, so the notebook is never left stale
function M.flush()
    for _ = 1, 2 do
        for _, process in pairs(vim.tbl_extend("force", {}, running)) do
            process:wait(5000)
        end
        for path, next_run in pairs(queued) do
            local command = vim.list_extend({ bin .. "jupytext" }, next_run[1])
            command[#command + 1] = path
            vim.system(command):wait(5000)
            queued[path] = nil
        end
    end
end

-- ── Kernels and cells ────────────────────────────────────────────────

local function kernel_running()
    local ok, kernels = pcall(vim.fn.MoltenStatusLineKernels, true)
    return ok and kernels ~= ""
end

local function run(command, on_done)
    vim.system(command, { text = true }, vim.schedule_wrap(function(result)
        on_done(result.code == 0, vim.trim((result.stderr or "") .. (result.stdout or "")))
    end))
end

--- Start a kernel for the project's virtual environment, then call `ready`
function M.start(ready)
    require("lazy").load({ plugins = { "molten-nvim" } })
    local buf, python = vim.api.nvim_get_current_buf(), require("util.python").find()
    if not python then
        return notify("No .venv found. Create one with `uv venv`, or pick one with <leader>mv.", vim.log.levels.WARN)
    end
    local venv = vim.fs.dirname(vim.fs.dirname(python))
    local project = vim.fs.basename(vim.fs.dirname(venv))
    local name = project:lower():gsub("[^%w_.-]", "-") .. "-" .. vim.fn.sha256(venv):sub(1, 6)

    local function launch()
        run({ python, "-m", "ipykernel", "install", "--user", "--name", name, "--display-name",
            "Python (" .. project .. ")" }, function(ok, output)
            if not ok then
                return notify("Could not register the kernel:\n" .. output, vim.log.levels.ERROR)
            end
            if not vim.api.nvim_buf_is_valid(buf) then
                return
            end
            if ready then
                vim.api.nvim_create_autocmd("User", {
                    pattern = "MoltenKernelReady",
                    once = true,
                    callback = vim.schedule_wrap(function()
                        if vim.api.nvim_get_current_buf() == buf then
                            ready()
                        end
                    end),
                })
            end
            vim.api.nvim_buf_call(buf, function()
                vim.cmd("MoltenInit " .. name)
            end)
        end)
    end

    notify("Starting kernel for " .. project .. "…")
    run({ python, "-c", "import ipykernel" }, function(ok)
        if ok then
            return launch()
        end
        vim.ui.select({ "Yes", "No" }, { prompt = "Install ipykernel into " .. venv .. "?" }, function(choice)
            if choice ~= "Yes" then
                return
            end
            run({ "uv", "pip", "install", "--python", python, "ipykernel" }, function(installed, output)
                if installed then
                    launch()
                else
                    notify("Could not install ipykernel:\n" .. output, vim.log.levels.ERROR)
                end
            end)
        end)
    end)
end

local function with_kernel(action)
    if kernel_running() then
        action()
    else
        M.start(action)
    end
end

--- Every cell as { first, last, markdown }, marker lines excluded
function M.cells(buf)
    local lines = vim.api.nvim_buf_get_lines(buf or 0, 0, -1, false)
    local cells, current = {}, { marker = 0, first = 1 }
    local function close(last)
        current.last = last
        while current.last >= current.first and vim.trim(lines[current.last]) == "" do
            current.last = current.last - 1
        end
        cells[#cells + 1] = current
    end
    for number, line in ipairs(lines) do
        if line:match("^# %%%%") then
            close(number - 1)
            current = { marker = number, first = number + 1, markdown = line:find("[markdown]", 1, true) ~= nil }
        end
    end
    close(#lines)
    return cells
end

local function current_cell()
    local cells, cursor = M.cells(), vim.api.nvim_win_get_cursor(0)[1]
    for index = #cells, 1, -1 do
        if cells[index].marker <= cursor then
            return cells, index
        end
    end
end

local function evaluate(cell)
    if not cell.markdown and cell.last >= cell.first then
        vim.fn.MoltenEvaluateRange(cell.first, cell.last)
    end
end

--- Run the cell under the cursor; `advance` moves on to the next one
function M.run_cell(advance)
    with_kernel(function()
        local cells, index = current_cell()
        evaluate(cells[index])
        if advance and cells[index + 1] then
            local target = math.min(cells[index + 1].marker + 1, vim.api.nvim_buf_line_count(0))
            vim.api.nvim_win_set_cursor(0, { target, 0 })
        end
    end)
end

--- Run every cell from the top to the cursor
function M.run_above()
    with_kernel(function()
        local cells, index = current_cell()
        for i = 1, index do
            if not (i == 1 and cells[1].marker == 0) or #cells == 1 then
                evaluate(cells[i])
            end
        end
    end)
end

function M.run_selection()
    local first, last = vim.fn.line("v"), vim.fn.line(".")
    if first > last then
        first, last = last, first
    end
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
    with_kernel(function()
        vim.fn.MoltenEvaluateRange(first, last)
    end)
end

function M.run_line()
    with_kernel(function()
        vim.cmd("MoltenEvaluateLine")
    end)
end

function M.jump(step)
    local cells, index = current_cell()
    local target = cells[index + step]
    if target then
        vim.api.nvim_win_set_cursor(0, { math.min(target.marker + 1, vim.api.nvim_buf_line_count(0)), 0 })
    end
end

function M.insert_cell()
    local cells, index = current_cell()
    local at = cells[index + 1] and cells[index + 1].marker - 1 or vim.api.nvim_buf_line_count(0)
    vim.api.nvim_buf_set_lines(0, at, at, false, { "# %%", "" })
    vim.api.nvim_win_set_cursor(0, { at + 2, 0 })
    vim.cmd.startinsert()
end

return M
