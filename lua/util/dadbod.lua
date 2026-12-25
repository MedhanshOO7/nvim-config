local M = {}

local output_bufnr = nil
local output_winid = nil
local latest_query = 0

function M.get_mysql_bin()
    local xampp_mysql = "/opt/lampp/bin/mysql"
    if vim.fn.executable(xampp_mysql) == 1 then
        return xampp_mysql
    elseif vim.fn.executable("mariadb") == 1 then
        return "mariadb"
    elseif vim.fn.executable("mysql") == 1 then
        return "mysql"
    end
    return "mysql"
end

function M.connection(url)
    require("lazy").load({ plugins = { "vim-dadbod" } })
    local ok, resolved = pcall(vim.fn["db#resolve"], url or "")
    if not ok then
        return nil
    end

    local parsed = vim.fn["db#url#parse"](resolved)
    if parsed.scheme ~= "mysql" and parsed.scheme ~= "mariadb" then
        return nil
    end
    local database = (parsed.path or ""):gsub("^/", "")
    if database == "" then
        return nil
    end

    local password = parsed.password
    parsed.password = nil
    local command = vim.fn["db#adapter#dispatch"](vim.fn["db#url#format"](parsed), "interactive")
    command[1] = M.get_mysql_bin()
    command[#command] = "--database=" .. database
    if parsed.host and parsed.port and not parsed.host:find("/", 1, true)
        and not (parsed.params or {}).protocol and not (parsed.params or {}).socket then
        table.insert(command, 2, "--protocol=TCP")
    end
    return { command = command, database = database, password = password }
end

local function has_selected_connection()
    return vim.w.db or vim.t.db or vim.b.db or vim.g.db or vim.env.DATABASE_URL
end

local function query_command(connection, sql, tabular)
    local args = tabular and { "-t", "-e", sql } or { "-s", "-N", "-e", sql }
    local opts = { text = true }
    if connection.password then
        opts.env = { MYSQL_PWD = connection.password }
    end
    return vim.list_extend(vim.deepcopy(connection.command), args), opts
end

function M.query_lines(connection, sql, tabular)
    local command, opts = query_command(connection, sql, tabular)
    local ok, process = pcall(vim.system, command, opts)
    if not ok then
        return nil
    end
    local result = process:wait(5000)
    if result.code == 0 then
        return vim.split(result.stdout or "", "\n", { trimempty = true })
    end
end

function M.describe_sql(table_name)
    return "DESCRIBE `" .. table_name:gsub("`", "``") .. "`;"
end

function M.get_databases()
    local bin = M.get_mysql_bin()
    local result = vim.fn.systemlist({ bin, "-u", "root", "-s", "-N", "-e", "SHOW DATABASES;" })
    if vim.v.shell_error ~= 0 then
        return {}
    end
    local ignored = {
        information_schema = true,
        performance_schema = true,
        mysql = true,
        phpmyadmin = true,
        sys = true,
    }
    local databases = {}
    for _, db in ipairs(result) do
        local name = vim.trim(db)
        if name ~= "" and not ignored[name] then
            table.insert(databases, name)
        end
    end
    return databases
end

function M.select_database(callback)
    local bufnr = vim.api.nvim_get_current_buf()
    local databases = M.get_databases()

    if #databases == 0 then
        vim.notify("No databases found in MariaDB. Is XAMPP running?", vim.log.levels.WARN, { title = "Dadbod / SQL" })
        return
    end

    vim.ui.select(databases, {
        prompt = "Select MariaDB Database for Current File:",
        format_item = function(item)
            return "󰆼 " .. item
        end,
    }, function(choice)
        if choice and vim.api.nvim_buf_is_valid(bufnr) then
            vim.b[bufnr].db = "mariadb://root@/" .. vim.fn["db#url#encode"](choice)
            pcall(vim.fn["vim_dadbod_completion#fetch"], bufnr)
            vim.notify("Connected to: " .. choice, vim.log.levels.INFO, { title = "Dadbod / SQL" })
            if callback then
                callback(choice)
            end
        end
    end)
end

function M.view_table_schema()
    local bufnr = vim.api.nvim_get_current_buf()
    local function show_schema(connection)
        local selected_db = connection.database
        local tables = M.query_lines(connection, "SHOW TABLES;") or {}
        if #tables == 0 then
            vim.notify("No tables found in " .. selected_db, vim.log.levels.WARN, { title = "Schema Viewer" })
            return
        end

        vim.ui.select(tables, {
            prompt = "Select Table to View Schema (" .. selected_db .. "):",
            format_item = function(item)
                return "󰓫 " .. item
            end,
        }, function(table_name)
            if not table_name then return end
            local schema = M.query_lines(connection, M.describe_sql(table_name), true)
            if not schema then
                vim.notify("Could not read table schema", vim.log.levels.ERROR, { title = "Schema Viewer" })
                return
            end

            local float_buf = vim.api.nvim_create_buf(false, true)
            vim.api.nvim_buf_set_lines(float_buf, 0, -1, false, schema)
            vim.bo[float_buf].buftype = "nofile"
            vim.bo[float_buf].bufhidden = "wipe"
            vim.bo[float_buf].filetype = "markdown"

            local width = 0
            for _, line in ipairs(schema) do
                if #line > width then width = #line end
            end
            width = math.min(math.max(width + 4, 65), vim.o.columns - 4)
            local height = math.min(#schema + 2, vim.o.lines - 4)

            local win = vim.api.nvim_open_win(float_buf, true, {
                relative = "editor",
                width = width,
                height = height,
                col = math.floor((vim.o.columns - width) / 2),
                row = math.floor((vim.o.lines - height) / 2),
                style = "minimal",
                border = "rounded",
                title = " 󰆼 Schema: " .. selected_db .. "." .. table_name .. " (q to close) ",
                title_pos = "center",
            })

            vim.keymap.set("n", "q", function() pcall(vim.api.nvim_win_close, win, true) end, { buffer = float_buf, silent = true })
            vim.keymap.set("n", "<Esc>", function() pcall(vim.api.nvim_win_close, win, true) end, { buffer = float_buf, silent = true })
        end)
    end

    local connection = M.connection()
    if connection then
        show_schema(connection)
    elseif has_selected_connection() then
        vim.notify("Select a valid MySQL or MariaDB database connection", vim.log.levels.WARN, { title = "Schema Viewer" })
    else
        M.select_database(function()
            local selected = M.connection(vim.b[bufnr].db)
            if selected then
                show_schema(selected)
            end
        end)
    end
end

local function get_current_statement()
    local cursor = vim.api.nvim_win_get_cursor(0)
    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    local sql = table.concat(lines, "\n")
    local position = cursor[2] + 1
    for row = 1, cursor[1] - 1 do
        position = position + #lines[row] + 1
    end

    local start, index = 1, 1
    local quote, previous
    while index <= #sql do
        local char = sql:sub(index, index)
        local next_char = sql:sub(index + 1, index + 1)
        if quote then
            if char == "\\" and quote ~= "`" or char == quote and next_char == quote then
                index = index + 1
            elseif char == quote then
                quote = nil
            end
        elseif char == "'" or char == '"' or char == "`" then
            quote = char
        elseif char == "#" or char == "-" and next_char == "-"
            and sql:sub(index + 2, index + 2):match("[%s%c]") then
            index = (sql:find("\n", index, true) or (#sql + 1)) - 1
        elseif char == "/" and next_char == "*" then
            index = (sql:find("*/", index + 2, true) or #sql) + 1
        elseif (char == "D" or char == "d")
            and sql:sub(index, index + 9):lower():match("^delimiter[ \t]$")
            and sql:sub(1, index - 1):match("[^\n]*$"):match("^%s*$") then
            return nil
        elseif char == ";" then
            local statement = vim.trim(sql:sub(start, index))
            if statement ~= ";" then
                if position <= index then
                    return statement
                end
                previous = statement
            end
            start = index + 1
        end
        index = index + 1
    end

    local tail = vim.trim(sql:sub(start))
    return tail ~= "" and tail or previous or ""
end

local function get_sql_text(mode)
    if mode == "v" or mode == "V" or mode == "\22" then
        local active = vim.api.nvim_get_mode().mode == mode
        local first = vim.fn.getpos(active and "v" or "'<")
        local last = vim.fn.getpos(active and "." or "'>")
        return table.concat(vim.fn.getregion(first, last, { type = mode }), "\n")
    end
    return get_current_statement()
end

local function execute_query(connection, sql, cur_win, cur_buf)
    local db_name = connection.database
    local cmd, opts = query_command(connection, sql, true)
    local start_time = vim.uv.hrtime()
    latest_query = latest_query + 1
    local query_id = latest_query

    vim.notify("Executing query on [" .. db_name .. "]…", vim.log.levels.INFO, { title = "SQL Runner" })

    local started = pcall(vim.system, cmd, opts, function(obj)
        local duration = (vim.uv.hrtime() - start_time) / 1e6
        vim.schedule(function()
            if query_id ~= latest_query then
                return
            end
            -- Create or reuse output buffer
            if not output_bufnr or not vim.api.nvim_buf_is_valid(output_bufnr) then
                output_bufnr = vim.api.nvim_create_buf(false, true)
                vim.bo[output_bufnr].buftype = "nofile"
                vim.bo[output_bufnr].bufhidden = "hide"
                vim.bo[output_bufnr].filetype = "dbout"
                pcall(vim.api.nvim_buf_set_name, output_bufnr, "[SQL Output]")

                local function close_output()
                    if output_winid and vim.api.nvim_win_is_valid(output_winid) then
                        if #vim.api.nvim_tabpage_list_wins(0) > 1 then
                            pcall(vim.api.nvim_win_close, output_winid, true)
                        end
                    end
                end
                vim.keymap.set("n", "q", close_output, { buffer = output_bufnr, silent = true, desc = "Close SQL Output" })
                vim.keymap.set("n", "<Esc>", close_output, { buffer = output_bufnr, silent = true, desc = "Close SQL Output" })
            end

            local out_text = obj.stdout or ""
            local err_text = obj.stderr or ""
            local is_error = (obj.code ~= 0)

            local header = {
                string.format("/* Database: %s | Client: %s | Time: %.2f ms | Status: %s */",
                    db_name,
                    vim.fn.fnamemodify(cmd[1], ":t"),
                    duration,
                    is_error and "ERROR (" .. obj.code .. ")" or "SUCCESS"
                ),
                "",
            }

            local all_lines = {}
            for _, h in ipairs(header) do table.insert(all_lines, h) end

            if is_error and err_text ~= "" then
                for line in err_text:gmatch("[^\r\n]+") do
                    table.insert(all_lines, line)
                end
            elseif out_text ~= "" then
                for line in out_text:gmatch("[^\r\n]+") do
                    table.insert(all_lines, line)
                end
            else
                table.insert(all_lines, "Query OK (Empty result set / 0 rows affected)")
            end

            vim.bo[output_bufnr].modifiable = true
            vim.api.nvim_buf_set_lines(output_bufnr, 0, -1, false, all_lines)
            vim.bo[output_bufnr].modifiable = false

            -- Open the split only while the editor is still at the query origin.
            if vim.api.nvim_get_current_win() == cur_win and vim.api.nvim_get_current_buf() == cur_buf
                and (not output_winid or not vim.api.nvim_win_is_valid(output_winid)
                    or vim.api.nvim_win_get_tabpage(output_winid) ~= vim.api.nvim_get_current_tabpage()) then
                vim.cmd("botright 14split")
                output_winid = vim.api.nvim_get_current_win()
                vim.api.nvim_win_set_buf(output_winid, output_bufnr)
                vim.api.nvim_set_current_win(cur_win)
            end

            if is_error then
                vim.notify("SQL Query failed. See [SQL Output] panel.", vim.log.levels.ERROR, { title = "SQL Runner" })
            else
                vim.notify(string.format("Query executed in %.2f ms ", duration), vim.log.levels.INFO, { title = "SQL Runner" })
            end
        end)
    end)
    if not started then
        vim.notify("Could not start the SQL client", vim.log.levels.ERROR, { title = "SQL Runner" })
    end
end

function M.run_sql(mode)
    local cur_win = vim.api.nvim_get_current_win()
    local cur_buf = vim.api.nvim_get_current_buf()
    local sql = get_sql_text(mode)
    if not sql then
        vim.notify("Use a visual selection for scripts with a custom DELIMITER", vim.log.levels.WARN, { title = "SQL Runner" })
        return
    end
    if vim.trim(sql) == "" then
        vim.notify("SQL query is empty", vim.log.levels.WARN, { title = "SQL Runner" })
        return
    end

    local connection = M.connection()
    if connection then
        execute_query(connection, sql, cur_win, cur_buf)
        return
    end

    if has_selected_connection() then
        vim.notify("Select a valid MySQL or MariaDB database connection", vim.log.levels.WARN, { title = "SQL Runner" })
        return
    end

    M.select_database(function()
        local selected = M.connection(vim.b[cur_buf].db)
        if selected then
            execute_query(selected, sql, cur_win, cur_buf)
        end
    end)
end

return M
