local function dap(method)
    return function()
        require("dap")[method]()
    end
end

return {
    {
        "mfussenegger/nvim-dap",
        dependencies = {
            {
                "igorlfs/nvim-dap-view",
                opts = {
                    auto_toggle = true,
                    winbar = { default_section = "scopes", sections = { "scopes", "watches", "breakpoints", "threads", "repl" } },
                },
            },
            { "theHamsta/nvim-dap-virtual-text", opts = {} },
        },
        keys = {
            { "<F5>", dap("continue"), desc = "Debug: start or continue" },
            { "<S-F5>", dap("terminate"), desc = "Debug: stop" },
            { "<F9>", dap("toggle_breakpoint"), desc = "Debug: breakpoint" },
            { "<F10>", dap("step_over"), desc = "Debug: step over" },
            { "<F11>", dap("step_into"), desc = "Debug: step into" },
            { "<F12>", dap("step_out"), desc = "Debug: step out" },
            { "<leader>dc", dap("continue"), desc = "Start or continue" },
            { "<leader>db", dap("toggle_breakpoint"), desc = "Breakpoint" },
            { "<leader>dB", function()
                vim.ui.input({ prompt = "Break when: " }, function(condition)
                    if condition and condition ~= "" then
                        require("dap").set_breakpoint(condition)
                    end
                end)
            end, desc = "Conditional breakpoint" },
            { "<leader>dh", dap("run_to_cursor"), desc = "Run to cursor" },
            { "<leader>di", dap("step_into"), desc = "Step into" },
            { "<leader>do", dap("step_over"), desc = "Step over" },
            { "<leader>dO", dap("step_out"), desc = "Step out" },
            { "<leader>dl", dap("run_last"), desc = "Run last again" },
            { "<leader>dt", dap("terminate"), desc = "Stop" },
            { "<leader>du", "<cmd>DapViewToggle<cr>", desc = "Toggle panels" },
            { "<leader>dw", "<cmd>DapViewWatch<cr>", mode = { "n", "x" }, desc = "Watch expression" },
        },
        config = function()
            local d = require("dap")
            local packages = vim.g.mason_root .. "/packages"

            d.adapters.codelldb = {
                type = "server",
                port = "${port}",
                executable = { command = packages .. "/codelldb/extension/adapter/codelldb", args = { "--port", "${port}" } },
            }
            for _, ft in ipairs({ "c", "cpp" }) do
                d.configurations[ft] = {
                    {
                        name = "Compile and debug this file",
                        type = "codelldb",
                        request = "launch",
                        cwd = "${workspaceFolder}",
                        program = function()
                            local run, path = require("util.run"), vim.api.nvim_buf_get_name(0)
                            vim.cmd("silent update")
                            local built = vim.system(run.compile_args(path, ft, vim.fs.dirname(path)), { text = true }):wait()
                            if built.code ~= 0 then
                                vim.notify(built.stderr, vim.log.levels.ERROR, { title = "Compile failed" })
                                return d.ABORT
                            end
                            return run.binary(path)
                        end,
                    },
                    {
                        name = "Debug an executable",
                        type = "codelldb",
                        request = "launch",
                        cwd = "${workspaceFolder}",
                        program = function()
                            return vim.fn.input("Executable: ", vim.fn.getcwd() .. "/build/", "file")
                        end,
                    },
                }
            end

            d.adapters.python = function(callback, config)
                if config.request == "attach" and config.connect then
                    callback({ type = "server", host = config.connect.host or "127.0.0.1", port = config.connect.port })
                else
                    callback({
                        type = "executable",
                        command = packages .. "/debugpy/venv/bin/python",
                        args = { "-m", "debugpy.adapter" },
                    })
                end
            end
            local function python(name, extra)
                return vim.tbl_extend("force", {
                    name = name,
                    type = "python",
                    request = "launch",
                    program = "${file}",
                    console = "integratedTerminal",
                    justMyCode = false,
                    pythonPath = function()
                        return require("util.python").find() or vim.fn.exepath("python3")
                    end,
                }, extra or {})
            end
            d.configurations.python = {
                python("Debug this file"),
                python("Debug this file with arguments", {
                    args = function()
                        return vim.split(vim.fn.input("Arguments: "), " ", { trimempty = true })
                    end,
                }),
            }

            d.adapters["pwa-node"] = {
                type = "server",
                host = "localhost",
                port = "${port}",
                executable = { command = packages .. "/js-debug-adapter/js-debug-adapter", args = { "${port}" } },
            }
            for _, ft in ipairs({ "javascript", "typescript" }) do
                d.configurations[ft] = {
                    { name = "Debug this file", type = "pwa-node", request = "launch", program = "${file}", cwd = "${workspaceFolder}" },
                    {
                        name = "Attach to Node",
                        type = "pwa-node",
                        request = "attach",
                        cwd = "${workspaceFolder}",
                        processId = function() return require("dap.utils").pick_process() end,
                    },
                }
            end

            vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticSignError" })
            vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticSignWarn" })
            vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticSignInfo", linehl = "CursorLine" })
        end,
    },
}
