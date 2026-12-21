local M = {}

local function command_for(path)
  require("code_runner")
  local options = require("code_runner.options").get()
  return require("code_runner.utils").new(options):getCommand(vim.bo.filetype, path)
end

--- Run a command via jobstart with live output and completion notification.
---@param cmd string The shell command to execute
---@param cwd string Working directory
---@param label string Notification title
function M.run_with_notify(cmd, cwd, label, cleanup)
  label = label or "Code Runner"
  cwd = cwd or vim.fn.expand("%:p:h")

  vim.notify("Running: " .. cmd, vim.log.levels.INFO, { title = label })

  local output_lines = {}

  local job = vim.fn.jobstart(cmd, {
    cwd = cwd,
    stdout_buffered = true,
    stderr_buffered = true,
    on_stdout = function(_, data)
      if data then
        for _, line in ipairs(data) do
          if line ~= "" then
            table.insert(output_lines, line)
            vim.schedule(function()
              print(line)
            end)
          end
        end
      end
    end,
    on_stderr = function(_, data)
      if data then
        for _, line in ipairs(data) do
          if line ~= "" then
            table.insert(output_lines, line)
            vim.schedule(function()
              vim.notify(line, vim.log.levels.WARN, { title = label })
            end)
          end
        end
      end
    end,
    on_exit = function(_, code)
      if cleanup then cleanup() end
      vim.schedule(function()
        if code == 0 then
          vim.notify("Run OK", vim.log.levels.INFO, { title = label })
        else
          local tail = table.concat(output_lines, "\n")
          if #tail > 0 then
            tail = tail:sub(-200)
          end
          vim.notify(
            "Run failed (exit " .. code .. ")" .. (#tail > 0 and "\n" .. tail or ""),
            vim.log.levels.ERROR,
            { title = label }
          )
        end
      end)
    end,
  })
  if job <= 0 then
    if cleanup then cleanup() end
    vim.notify("Could not start the runner", vim.log.levels.ERROR, { title = label })
  end
  return job
end

--- Run the current file with completion notification.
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
  M.run_with_notify(cmd, vim.fn.expand("%:p:h"), "Code Runner")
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
  M.run_with_notify(cmd, cwd, "Code Selection", function()
    vim.uv.fs_unlink(path)
  end)
end

return M
