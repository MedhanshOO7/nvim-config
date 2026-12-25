-- Theme choice and transparency, remembered between sessions.
local M = {}

local state_file = vim.fn.stdpath("state") .. "/theme.json"
local matugen_file = vim.fn.expand("~/.config/nvim/lua/matugen-colors.lua")

M.themes = {
    "duskfox", "nightfox", "tokyonight-night", "tokyonight-storm",
    "catppuccin-mocha", "kanagawa-wave", "matugen",
}
M.state = { theme = "duskfox", transparent = true }

local function save()
    vim.fn.writefile({ vim.json.encode(M.state) }, state_file)
end

local function matugen()
    local ok, c = pcall(dofile, matugen_file)
    if not ok or type(c) ~= "table" then
        vim.notify("No matugen colours found, using duskfox", vim.log.levels.WARN)
        return vim.cmd.colorscheme("duskfox")
    end
    require("mini.base16").setup({
        palette = {
            base00 = c.surface, base01 = c.surface_container, base02 = c.surface_container_highest,
            base03 = c.outline, base04 = c.on_surface_variant, base05 = c.on_surface,
            base06 = c.on_surface, base07 = c.inverse_surface, base08 = c.error,
            base09 = c.tertiary, base0A = c.tertiary, base0B = c.secondary,
            base0C = c.on_tertiary_container, base0D = c.primary, base0E = c.on_primary_container,
            base0F = c.outline,
        },
    })
    vim.g.colors_name = "matugen"
    vim.api.nvim_exec_autocmds("ColorScheme", { pattern = "matugen" })
end

-- One transparency rule for every theme, so none needs its own option
local function clear_backgrounds()
    if not M.state.transparent then
        return
    end
    for _, name in ipairs({
        "Normal", "NormalNC", "NormalFloat", "FloatBorder", "FloatTitle", "SignColumn", "LineNr", "CursorLineNr",
        "FoldColumn", "EndOfBuffer", "WinSeparator", "MsgArea", "TabLineFill", "StatusLine", "StatusLineNC",
        "SnacksPicker", "SnacksPickerBorder", "SnacksPickerTitle", "MiniTablineFill", "MiniStatuslineFilename",
        "TreesitterContextLineNumber", "WhichKeyNormal",
    }) do
        local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
        hl.bg, hl.ctermbg = nil, nil
        vim.api.nvim_set_hl(0, name, hl)
    end
    -- Completion popups: same see-through look and border. The selected row keeps its colour.
    for name, from in pairs({
        BlinkCmpMenu = "Pmenu", BlinkCmpLabelDetail = "PmenuExtra", BlinkCmpLabelDescription = "PmenuExtra",
        BlinkCmpDoc = "NormalFloat", BlinkCmpSignatureHelp = "NormalFloat",
        BlinkCmpMenuBorder = "FloatBorder", BlinkCmpDocBorder = "FloatBorder",
        BlinkCmpDocSeparator = "FloatBorder", BlinkCmpSignatureHelpBorder = "FloatBorder",
    }) do
        vim.api.nvim_set_hl(0, name, { fg = vim.api.nvim_get_hl(0, { name = from, link = false }).fg })
    end
end

-- Underline the argument being filled in. Themes tend to dim it instead.
-- No text colour is set, so the type keeps its syntax colours.
local function mark_active_parameter()
    local accent = vim.api.nvim_get_hl(0, { name = "Function", link = false }).fg
    vim.api.nvim_set_hl(0, "LspSignatureActiveParameter", { underline = true, bold = true, sp = accent })
end

function M.apply(name)
    if name == "matugen" then
        matugen()
    elseif not pcall(vim.cmd.colorscheme, name) then
        vim.cmd.colorscheme("habamax")
    end
end

function M.pick()
    vim.ui.select(M.themes, { prompt = "Theme" }, function(choice)
        if choice then
            M.state.theme = choice
            save()
            M.apply(choice)
        end
    end)
end

function M.toggle_transparency()
    M.state.transparent = not M.state.transparent
    save()
    M.apply(M.state.theme)
end

function M.setup()
    local file = io.open(state_file, "r")
    if file then
        local ok, state = pcall(vim.json.decode, file:read("*a"))
        file:close()
        if ok and type(state) == "table" then
            M.state = vim.tbl_extend("force", M.state, state)
        end
    end
    local group = vim.api.nvim_create_augroup("user_theme", { clear = true })
    vim.api.nvim_create_autocmd("ColorScheme", {
        group = group,
        callback = function()
            clear_backgrounds()
            mark_active_parameter()
        end,
    })
    -- matugen signals running editors after it writes new colours
    vim.api.nvim_create_autocmd("Signal", {
        group = group,
        pattern = "SIGUSR1",
        callback = vim.schedule_wrap(function()
            if M.state.theme == "matugen" then
                M.apply("matugen")
            end
        end),
    })
    M.apply(M.state.theme)
end

return M
