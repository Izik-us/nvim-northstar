local M = {}

local signs = {
  DapBreakpoint = { "●", "DiagnosticError" },
  DapBreakpointCondition = { "◆", "DiagnosticWarn" },
  DapLogPoint = { "◇", "DiagnosticInfo" },
  DapStopped = { "▶", "DiagnosticOk", "Visual" },
  DapBreakpointRejected = { "○", "DiagnosticHint" },
}

function M.setup(dap, options)
  local dapui = require("dapui")
  for name, sign in pairs(signs) do
    vim.fn.sign_define(name, { text = sign[1], texthl = sign[2], linehl = sign[3] or "", numhl = sign[2] })
  end

  dapui.setup({
    layouts = {
      {
        elements = {
          { id = "scopes", size = 0.40 },
          { id = "watches", size = 0.20 },
          { id = "stacks", size = 0.25 },
          { id = "breakpoints", size = 0.15 },
        },
        size = 44,
        position = "left",
      },
      {
        elements = { { id = "repl", size = 0.5 }, { id = "console", size = 0.5 } },
        size = 10,
        position = "bottom",
      },
    },
    floating = { border = "rounded" },
  })

  if options.virtual_text then
    require("nvim-dap-virtual-text").setup({ virt_text_pos = "eol", highlight_changed_variables = true })
  end

  if options.auto_open_ui then
    dap.listeners.before.attach.northstar_ui = function() dapui.open({ reset = true }) end
    dap.listeners.before.launch.northstar_ui = function() dapui.open({ reset = true }) end
  end
  if options.auto_close_ui then
    dap.listeners.before.event_terminated.northstar_ui = function() dapui.close() end
    dap.listeners.before.event_exited.northstar_ui = function() dapui.close() end
  end
end

--- Text for the statusline while a session is active.
function M.status()
  if not package.loaded["dap"] then return "" end
  local status = require("dap").status()
  return status ~= "" and (" " .. status) or ""
end

return M
