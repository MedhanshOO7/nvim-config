return {
    {
        "zbirenbaum/copilot.lua",
        cmd = "Copilot",
        event = "InsertEnter",
        opts = {
            should_attach = function(bufnr, name)
                if not vim.bo[bufnr].buflisted or vim.bo[bufnr].buftype ~= "" then
                    return false
                end
                local stat = name ~= "" and vim.uv.fs_stat(name)
                return not vim.b[bufnr].large_file
                    and not vim.b[bufnr].bigfile
                    and not (stat and stat.size > 100 * 1024)
            end,
            panel = {
                enabled = true,
                auto_refresh = false,
                keymap = { jump_prev = "[[", jump_next = "]]", accept = "<CR>", refresh = "gr", open = "<M-CR>" },
                layout = { position = "bottom", ratio = 0.4 },
            },
            suggestion = {
                enabled = true,
                auto_trigger = true,
                debounce = 50,
                keymap = {
                    accept = false, -- <Tab> handled in cmp.lua
                    accept_word = false, -- lazy key below
                    accept_line = "<M-l>",
                    next = "<M-]>",
                    prev = "<M-[>",
                    dismiss = "<C-]>",
                },
            },
            filetypes = {
                ["*"] = true,
                help = false,
                svn = false,
                cvs = false,
                ["."] = false,
                TelescopePrompt = false,
                snacks_picker_input = false,
                ["dap-repl"] = false,
            },
        },
        keys = {
            {
                "<M-w>",
                function()
                    require("copilot.suggestion").accept_word()
                end,
                mode = "i",
                desc = "Copilot: Accept word",
            },
            { "<leader>Cp", "<cmd>Copilot panel<cr>", desc = "Copilot: Panel" },
            { "<leader>Cs", "<cmd>Copilot status<cr>", desc = "Copilot: Status" },
            { "<leader>Ca", "<cmd>Copilot auth<cr>", desc = "Copilot: Auth" },
            {
                "<leader>Cd",
                function()
                    local client = require("copilot.client")
                    if client.is_disabled() then
                        vim.cmd("Copilot enable")
                        vim.notify("Copilot ENABLED 󰚩", vim.log.levels.INFO)
                    else
                        vim.cmd("Copilot disable")
                        vim.notify("Copilot DISABLED 󰂭", vim.log.levels.INFO)
                    end
                end,
                desc = "Toggle Copilot engine",
            },
        },
    },

    {
        "CopilotC-Nvim/CopilotChat.nvim",
        branch = "main",
        build = vim.fn.executable("make") == 1 and "make tiktoken" or nil,
        cmd = {
            "CopilotChat",
            "CopilotChatToggle",
            "CopilotChatOpen",
            "CopilotChatClose",
            "CopilotChatStop",
            "CopilotChatReset",
            "CopilotChatModels",
            "CopilotChatPrompts",
            "CopilotChatExplain",
            "CopilotChatFix",
            "CopilotChatReview",
            "CopilotChatOptimize",
            "CopilotChatDocs",
            "CopilotChatTests",
            "CopilotChatTestsFile",
            "CopilotChatCommit",
            "CopilotChatNotes",
            "CopilotChatAlgorithm",
            "CopilotChatSQL",
        },
        dependencies = {
            "zbirenbaum/copilot.lua",
            { "nvim-lua/plenary.nvim", branch = "master" },
        },
        opts = function()
            local base = require("CopilotChat.config.prompts").COPILOT_INSTRUCTIONS.system_prompt
            return {
                -- Append to the default instructions instead of replacing them
                system_prompt = base .. [[

You are a senior software engineer and CS mentor. Lead with the answer, no filler.
Challenge flawed proposals and explain why they fail (edge cases, races, leaks, perf).
Ask a targeted question if language, environment, or constraints are ambiguous.
Prefer clean, idiomatic, testable code. Explain non-obvious decisions concisely.
For algorithms: intuition, invariant, time/space complexity, edge cases.
For SQL: explicit JOINs, logical execution order, index use.
For systems/Linux: processes, syscalls, fds, signals, permissions.
]],
                tools = { "file", "glob", "grep", "gitdiff", "buffer" },
                auto_insert_mode = true,
                show_folds = false,
                window = { layout = "vertical", width = 0.4, title = " Copilot Chat " },
                headers = { user = " User ", assistant = " Copilot ", tool = " Tool " },
                mappings = {
                    complete = { insert = "<Tab>" },
                    close = { normal = "q", insert = "<C-c>" },
                    reset = { normal = "<C-l>", insert = "<C-l>" },
                },
                prompts = {
                    Explain = {
                        prompt = "Explain this like a senior engineer teaching: purpose, step-by-step execution flow, key mechanisms/APIs, a minimal example, and common pitfalls. Focus on mechanics, not syntax.",
                    },
                    Fix = {
                        prompt = "Debug this: root cause, why it happens, the minimal correct fix, why it won't regress, and edge cases still worth testing.",
                    },
                    Review = {
                        prompt = "Review this code. Cover correctness, edge cases, performance/complexity, readability, and security. List issues by severity, each with a concrete fix.",
                    },
                    Optimize = {
                        prompt = "Optimize this while preserving external behavior. Name the bottlenecks, give the improved code, and state the complexity/trade-offs.",
                    },
                    Docs = {
                        prompt = "Write concise docs in the language's native docstring format: purpose, parameters, returns/errors, a short usage example, and important invariants.",
                    },
                    Commit = {
                        prompt = "Write a Conventional Commits message for these changes: `<type>(<scope>): <imperative summary under 50 chars>` plus a short body (what, why, breaking changes).",
                    },
                    Notes = {
                        prompt = "Turn this into concise hierarchical study notes: core concepts, key mechanics, complexity/trade-offs, revision pitfalls. Bold key terms, backtick code and APIs.",
                    },
                    Algorithm = {
                        prompt = "Analyze this algorithm: intuition, strategy, correctness invariant, best/average/worst time and space complexity, and tricky edge cases.",
                    },
                    SQL = {
                        prompt = "Analyze this SQL: purpose, logical execution order, join/aggregation correctness and NULL handling, indexing/SARGability, and an improved query if needed.",
                    },

                    -- Test generation: selection or cursor context
                    Tests = {
                        description = "Generate tests for the selected code",
                        prompt = [[Write a complete test suite for the selected code.
Detect the testing framework from the project/language and follow its idioms (pytest, Jest/Vitest, Go testing, Rust #[test], GoogleTest, JUnit, etc.).
Cover: happy paths; boundaries (empty, zero, min/max, single element); invalid input and expected errors; state/concurrency cases if relevant.
Use descriptive test names, arrange/act/assert structure, and parametrize where it reduces repetition.
Output one runnable code block. Mention any mocks or fixtures needed.]],
                    },
                    -- Test generation: whole active buffer
                    TestsFile = {
                        description = "Generate tests for the whole current file",
                        prompt = [[#buffer:active

Write a complete test suite for every public function/class in this file.
Detect the testing framework from the project/language and follow its idioms.
Cover happy paths, boundaries, invalid input/errors, and state/concurrency where relevant.
Output one runnable test file with imports and a suggested filename.]],
                    },
                },
            }
        end,
        config = function(_, opts)
            require("CopilotChat").setup(opts)

            vim.api.nvim_create_autocmd("FileType", {
                group = vim.api.nvim_create_augroup("UserCopilotChat", { clear = true }),
                pattern = "copilot-chat",
                callback = function()
                    vim.opt_local.relativenumber = false
                    vim.opt_local.number = false
                end,
            })
        end,
        keys = {
            { "<leader>Cc", "<cmd>CopilotChatToggle<cr>", desc = "CopilotChat: Toggle" },
            {
                "<leader>Cq",
                function()
                    vim.ui.input({ prompt = "Ask Copilot: " }, function(input)
                        if input and input ~= "" then
                            require("CopilotChat").ask(input)
                        end
                    end)
                end,
                desc = "CopilotChat: Quick prompt",
            },
            { "<leader>Ce", "<cmd>CopilotChatExplain<cr>", mode = { "n", "v" }, desc = "CopilotChat: Explain" },
            { "<leader>Cf", "<cmd>CopilotChatFix<cr>", mode = { "n", "v" }, desc = "CopilotChat: Fix" },
            { "<leader>Cr", "<cmd>CopilotChatReview<cr>", mode = { "n", "v" }, desc = "CopilotChat: Review" },
            { "<leader>Co", "<cmd>CopilotChatOptimize<cr>", mode = { "n", "v" }, desc = "CopilotChat: Optimize" },
            { "<leader>Cn", "<cmd>CopilotChatNotes<cr>", mode = { "n", "v" }, desc = "CopilotChat: Notes" },
            { "<leader>Ct", "<cmd>CopilotChatTests<cr>", mode = { "n", "v" }, desc = "CopilotChat: Tests (selection)" },
            { "<leader>CT", "<cmd>CopilotChatTestsFile<cr>", desc = "CopilotChat: Tests (whole file)" },
            { "<leader>CD", "<cmd>CopilotChatDocs<cr>", mode = { "n", "v" }, desc = "CopilotChat: Docs" },
            { "<leader>Cg", "<cmd>CopilotChatCommit<cr>", desc = "CopilotChat: Commit msg" },
            { "<leader>CR", "<cmd>CopilotChatReset<cr>", desc = "CopilotChat: Reset" },
            { "<leader>CM", "<cmd>CopilotChatModels<cr>", desc = "CopilotChat: Models" },
        },
    },
}
