return {
    -- Loads on the first build command, not when a C++ file opens
    {
        "Civitasv/cmake-tools.nvim",
        dependencies = { "nvim-lua/plenary.nvim" },
        cmd = { "CMakeGenerate", "CMakeBuild", "CMakeRun", "CMakeDebug", "CMakeSelectBuildType" },
        keys = {
            { "<leader>rg", "<cmd>CMakeGenerate<cr>", desc = "CMake: generate" },
            { "<leader>rb", "<cmd>CMakeBuild<cr>", desc = "CMake: build" },
            { "<leader>rx", "<cmd>CMakeRun<cr>", desc = "CMake: run target" },
            { "<leader>rd", "<cmd>CMakeDebug<cr>", desc = "CMake: debug target" },
            { "<leader>rt", "<cmd>CMakeSelectBuildTarget<cr>", desc = "CMake: choose target" },
            { "<leader>ry", "<cmd>CMakeSelectBuildType<cr>", desc = "CMake: debug or release" },
        },
        opts = {
            cmake_build_directory = "build",
            cmake_generate_options = { "-GNinja", "-DCMAKE_EXPORT_COMPILE_COMMANDS=1" },
            cmake_compile_commands_options = { action = "soft_link", target = vim.uv.cwd() },
        },
    },

    {
        "nvim-neotest/neotest",
        dependencies = {
            "nvim-neotest/nvim-nio",
            "nvim-lua/plenary.nvim",
            "nvim-neotest/neotest-python",
            "alfaix/neotest-gtest",
            "haydenmeade/neotest-jest",
        },
        keys = {
            { "<leader>tt", function() require("neotest").run.run() end, desc = "Nearest test" },
            { "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%")) end, desc = "This file" },
            { "<leader>tl", function() require("neotest").run.run_last() end, desc = "Last test again" },
            { "<leader>td", function()
                require("lazy").load({ plugins = { "nvim-dap" } })
                require("neotest").run.run({ strategy = "dap" })
            end, desc = "Debug nearest" },
            { "<leader>ts", function() require("neotest").summary.toggle() end, desc = "Summary" },
            { "<leader>to", function() require("neotest").output.open({ enter = true }) end, desc = "Output" },
            { "<leader>tx", function() require("neotest").run.stop() end, desc = "Stop" },
        },
        config = function()
            require("neotest").setup({
                adapters = {
                    require("neotest-python")({
                        runner = "pytest",
                        python = function(root)
                            return require("util.python").find(root) or "python3"
                        end,
                    }),
                    require("neotest-gtest").setup({}),
                    require("neotest-jest")({}),
                },
            })
        end,
    },
}
