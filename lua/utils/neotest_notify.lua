local M = {}

--- Run neotest tests with completion notification.
---@param args? string|table Arguments passed to require("neotest").run.run()
function M.run_with_notify(args)
  local ok, neotest = pcall(require, "neotest")
  if not ok then
    vim.notify("neotest not available", vim.log.levels.ERROR, { title = "Neotest" })
    return
  end

  local buffer = vim.api.nvim_get_current_buf()
  vim.notify("Tests running...", vim.log.levels.INFO, { title = "Neotest" })

  local function summarize()
    local passed, failed, skipped = 0, 0, 0
    for _, id in ipairs(neotest.state.adapter_ids()) do
      local counts = neotest.state.status_counts(id, { buffer = buffer })
      if counts then
        passed = passed + counts.passed
        failed = failed + counts.failed
        skipped = skipped + counts.skipped
      end
    end

    if passed + failed + skipped == 0 then
      vim.notify("No test results; see <leader>To", vim.log.levels.WARN, { title = "Neotest" })
      return
    end
    local message = ("Tests in this file: %d passed, %d failed"):format(passed, failed)
    if skipped > 0 then
      message = message .. ", " .. skipped .. " skipped"
    end
    vim.notify(message, failed > 0 and vim.log.levels.WARN or vim.log.levels.INFO, { title = "Neotest" })
  end

  require("nio").run(function()
    neotest.run.run(args)
  end, function(success, err)
    if not success then
      vim.schedule(function()
        vim.notify("Test run failed:\n" .. tostring(err), vim.log.levels.ERROR, { title = "Neotest" })
      end)
      return
    end
    -- The state consumer updates its counts shortly after the run ends
    vim.defer_fn(summarize, 300)
  end)
end

return M
