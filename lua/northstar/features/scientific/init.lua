local M = {}

local tools = {
  { name = "Python", executable = "python" },
  { name = "MATLAB", executable = "matlab" },
  { name = "Julia", executable = "julia" },
  { name = "R", executable = "R" },
}

function M.available_tools()
  local available = {}
  for _, tool in ipairs(tools) do
    local path = vim.fn.exepath(tool.executable)
    if path ~= "" then
      available[#available + 1] = { name = tool.name, path = path }
    end
  end
  return available
end

function M.setup()
  vim.api.nvim_create_user_command("NorthstarScientificInfo", function()
    local available = M.available_tools()
    local lines = { "Northstar scientific environment", "" }
    if #available == 0 then
      lines[#lines + 1] = "No supported scientific runtimes found on PATH."
    else
      for _, tool in ipairs(available) do
        lines[#lines + 1] = string.format("%s: %s", tool.name, tool.path)
      end
    end
    vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "Northstar Scientific" })
  end, { desc = "Show detected scientific-computing runtimes" })
end

return M
