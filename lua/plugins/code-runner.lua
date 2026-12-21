return {
    "CRAG666/code_runner.nvim",
    ft = { "python", "c", "cpp", "javascript", "typescript", "lua", "php", "markdown" },
    cmd = { "RunCode", "RunFile", "RunProject", "RunClose" },
    keys = {
        {
            "<leader>rf",
            function()
                require("utils.code_runner_notify").run_current_file()
            end,
            desc = "Run: Current file (notification)",
        },
        { "<leader>rp", "<cmd>RunProject<cr>", desc = "Run: Project" },
        { "<leader>rc", "<cmd>RunClose<cr>", desc = "Run: Close runner window" },
    },
    opts = function()
        local is_win = vim.fn.has("win32") == 1
        local function compile_and_run(compiler)
            return function()
                local executable = vim.fn.shellescape(vim.fn.tempname() .. (is_win and ".exe" or ""))
                local include = vim.fn.shellescape(vim.fn.expand("%:p:h"))
                return ("%s -Wall -Wextra -g -I%s $file -o %s && %s"):format(compiler, include, executable, executable)
            end
        end
        return {
            mode = "toggleterm",
            focus = true,
            startinsert = true,
            filetype = {
                python = function()
                    local directory = vim.api.nvim_buf_get_name(0) ~= "" and vim.fn.expand("%:p:h") or vim.fn.getcwd()
                    local python = require("utils.python_env").for_project(directory)
                        or (is_win and "python" or "python3")
                    return string.format("%s -u", vim.fn.shellescape(python))
                end,
                typescript = "deno run",
                javascript = "node",
                php = "php",
                rust = is_win and { "cd $dir &&", "rustc $fileName &&", "$dir\\$fileNameWithoutExt.exe" }
                    or { "cd $dir &&", "rustc $fileName &&", "$dir/$fileNameWithoutExt" },
                c = compile_and_run("gcc -std=c17"),
                cpp = compile_and_run("g++ -std=c++20"),
                sh = "bash",
                zsh = "zsh",
                ps1 = "powershell -ExecutionPolicy Bypass -File",
                bat = "cmd /c",
                cmd = "cmd /c",
                lua = "nvim -l",
                go = "go run",
                markdown = "report-tool $fileName",
                html = "xdg-open $fileName",
            },
        }
    end,
    config = function(_, opts)
        require("code_runner").setup(opts)
    end,
}
