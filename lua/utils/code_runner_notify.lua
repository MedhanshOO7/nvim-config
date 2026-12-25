local M = {}

local function command_for(path)
  require("code_runner")
  local options = require("code_runner.options").get()
  return require("code_runner.utils").new(options):getCommand(vim.bo.filetype, path)
end

local runner

--- Run a command in a terminal, so output is live and input() works.
--- Running again replaces the previous run. Close the finished one with q.
---@param cmd string The shell command to execute
---@param cwd string Working directory
---@param label string Notification title
---@param cleanup? fun() Called once the command has ended
function M.run_in_terminal(cmd, cwd, label, cleanup)
  require("toggleterm") -- loads the plugin and applies the preferred position
  if runner then
    runner:shutdown()
  end

  local this
  this = require("toggleterm.terminal").Terminal:new({
    cmd = cmd,
    dir = cwd,
    display_name = label,
    hidden = true,
    close_on_exit = false,
    on_exit = function(term, _, code)
      if cleanup then cleanup() end
      vim.schedule(function()
        if runner ~= this then return end -- replaced by a newer run
        -- Normal mode, so the output can be scrolled and q closes it
        if vim.api.nvim_get_current_buf() == term.bufnr then
          vim.cmd("stopinsert")
        end
        if code == 0 then
          vim.notify("Run OK", vim.log.levels.INFO, { title = label })
        else
          vim.notify("Run failed (exit " .. code .. ")", vim.log.levels.ERROR, { title = label })
        end
      end)
    end,
  })
  runner = this
  this:open()
end

--- Run the current file in a terminal.
function M.run_current_file()
  local path = vim.api.nvim_buf_get_name(0)
  if path == "" then
    vim.notify("Save the file first", vim.log.levels.WARN, { title = "Code Runner" })
    return
  end
  local cmd = command_for(path)
  if not cmd then
    vim.notify("No run command configured for filetype: " .. vim.bo.filetype, vim.log.levels.WARN, { title = "Code Runner" })
    return
  end
  vim.cmd("silent update")
  M.run_in_terminal(cmd, vim.fn.expand("%:p:h"), "Code Runner")
end

local extensions = {
  python = "py", c = "c", cpp = "cpp", lua = "lua", php = "php",
  javascript = "js", typescript = "ts", sh = "sh", zsh = "zsh", go = "go", rust = "rs",
}

function M.run_selection(mode)
  local ft = vim.bo.filetype
  local extension = extensions[ft]
  if not extension then
    vim.notify("Selection runner is unavailable for " .. ft, vim.log.levels.WARN, { title = "Code Runner" })
    return
  end
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), {
    type = mode,
    exclusive = vim.o.selection == "exclusive",
  })
  if vim.trim(table.concat(lines, "\n")) == "" then return end
  if ft == "php" and not table.concat(lines, "\n"):match("^%s*<%?") then
    table.insert(lines, 1, "<?php")
  end

  local path = vim.fn.tempname() .. "." .. extension
  local cmd = command_for(path)
  if not cmd then return end
  if vim.fn.writefile(lines, path) ~= 0 then
    vim.notify("Could not prepare the selected code", vim.log.levels.ERROR, { title = "Code Runner" })
    return
  end
  local cwd = vim.api.nvim_buf_get_name(0) ~= "" and vim.fn.expand("%:p:h") or vim.fn.getcwd()
  M.run_in_terminal(cmd, cwd, "Code Selection", function()
    vim.uv.fs_unlink(path)
  end)
end

return M
