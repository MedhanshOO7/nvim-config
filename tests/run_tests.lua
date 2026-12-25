-- Checks the config: nvim --headless -c 'luafile tests/run_tests.lua'
-- Exits with an error code if anything fails.
local startup_messages = vim.api.nvim_exec2("messages", { output = true }).output
local config = vim.fn.stdpath("config")
local failed = 0

local function say(text)
    io.stdout:write(text .. "\n")
end

local function test(name, fn)
    local ok, err = pcall(fn)
    failed = failed + (ok and 0 or 1)
    say((ok and "ok    " or "FAIL  ") .. name .. (ok and "" or "\n      " .. tostring(err)))
end

local function none(list, what)
    assert(#list == 0, what .. ": " .. table.concat(list, ", "))
end

vim.api.nvim_exec_autocmds("User", { pattern = "VeryLazy" })
vim.wait(1000, function() return false end)

test("starts without errors", function()
    assert(not startup_messages:match("E%d+:") and not startup_messages:match("[Ee]rror"), startup_messages)
end)

test("every plugin loads", function()
    local bad = {}
    for name, plugin in pairs(require("lazy.core.config").plugins) do
        local ok, err = pcall(function() require("lazy").load({ plugins = { name } }) end)
        if not ok or not plugin._.loaded then
            bad[#bad + 1] = name .. " " .. tostring(err or "")
        end
    end
    none(bad, "not loaded")
end)

test("no key is claimed twice", function()
    local seen, bad = {}, {}
    for _, plugin in pairs(require("lazy.core.config").plugins) do
        for _, key in ipairs(type(plugin.keys) == "table" and plugin.keys or {}) do
            if type(key) == "table" and not key.ft then
                local modes = type(key.mode) == "table" and key.mode or { key.mode or "n" }
                for _, mode in ipairs(modes) do
                    local id = mode .. " " .. key[1]
                    if seen[id] then
                        bad[#bad + 1] = id
                    end
                    seen[id] = true
                end
            end
        end
    end
    none(bad, "claimed twice")
end)

test("group keys in the README exist", function()
    local source = {}
    for _, file in ipairs(vim.fn.globpath(config .. "/lua", "**/*.lua", false, true)) do
        source[#source + 1] = table.concat(vim.fn.readfile(file), "\n")
    end
    source = table.concat(source, "\n") -- some keys only exist once a language server attaches
    local bad, checked = {}, 0
    for _, line in ipairs(vim.fn.readfile(config .. "/README.md")) do
        local group, keys = line:match("^| `(%l)` [%a ]+ | (.*) |$")
        for key in (keys or ""):gmatch("`(%a)`") do
            local lhs = "<leader>" .. group .. key
            checked = checked + 1
            local toggle = group == "u" and source:find('"' .. key .. '"', 1, true)
            if vim.fn.maparg(lhs, "n") == "" and vim.fn.maparg(lhs, "x") == ""
                and not source:find(lhs, 1, true) and not toggle then
                bad[#bad + 1] = lhs
            end
        end
    end
    assert(checked > 40, "only found " .. checked .. " keys")
    none(bad, "missing")
end)

test("every theme applies", function()
    local theme, bad = require("config.theme"), {}
    for _, name in ipairs(theme.themes) do
        if name ~= "matugen" then -- needs colours generated on this machine
            theme.apply(name)
            if not vim.startswith(name, vim.g.colors_name or "?") then
                bad[#bad + 1] = name
            end
        end
    end
    theme.apply(theme.state.theme)
    none(bad, "not applied")
end)

test("the active argument is underlined", function()
    assert(vim.api.nvim_get_hl(0, { name = "LspSignatureActiveParameter" }).underline)
end)

for ft, text in pairs({ python = "def f(): return 1", cpp = "int main() { return 0; }", typescript = "const a = 1" }) do
    test(ft .. " is highlighted", function()
        local buf = vim.api.nvim_create_buf(true, false)
        vim.api.nvim_set_current_buf(buf)
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, { text })
        vim.bo[buf].filetype = ft
        assert(vim.wait(3000, function() return vim.treesitter.highlighter.active[buf] ~= nil end), "no highlighter")
    end)
end

test("the short C++ injection rules are used", function()
    local cpp = vim.tbl_filter(function(file)
        return file:find("/cpp/", 1, true)
    end, vim.treesitter.query.get_files("cpp", "injections"))
    assert(#cpp == 1 and vim.startswith(cpp[1], config), vim.inspect(cpp))
end)

say(failed == 0 and "All tests passed" or failed .. " failed")
vim.cmd(failed == 0 and "qall!" or "cquit 1")
