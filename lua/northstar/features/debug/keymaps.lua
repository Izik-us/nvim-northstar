-- One table drives lazy-loading, the real mappings and the documentation.
local M = {}

local function dap() return require("dap") end

local function set_and_save(action)
  return function()
    action()
    require("northstar.features.debug.breakpoints").save()
  end
end

local function prompted(prompt, apply)
  return set_and_save(function()
    vim.ui.input({ prompt = prompt }, function(value)
      if value and value ~= "" then
        apply(value)
        require("northstar.features.debug.breakpoints").save()
      end
    end)
  end)
end

M.list = {
  { "<leader>db", set_and_save(function() dap().toggle_breakpoint() end), "Toggle breakpoint" },
  { "<leader>dB", prompted("Break when (expression): ", function(v) dap().set_breakpoint(v) end), "Conditional breakpoint" },
  { "<leader>dh", prompted("Break on hit count: ", function(v) dap().set_breakpoint(nil, v) end), "Hit-count breakpoint" },
  { "<leader>dl", prompted("Log message ({expr} is evaluated): ",
    function(v) dap().set_breakpoint(nil, nil, v) end), "Logpoint" },
  { "<leader>dx", function() require("northstar.features.debug.breakpoints").clear() end, "Clear all breakpoints" },
  { "<leader>dE", function() dap().set_exception_breakpoints("default") end, "Exception breakpoints (defaults)" },
  { "<leader>dc", function() dap().continue() end, "Start / continue" },
  { "<leader>dC", function() dap().run_to_cursor() end, "Run to cursor" },
  { "<leader>dL", function() dap().run_last() end, "Run last configuration" },
  { "<leader>do", function() dap().step_over() end, "Step over" },
  { "<leader>di", function() dap().step_into() end, "Step into" },
  { "<leader>dO", function() dap().step_out() end, "Step out" },
  { "<leader>dp", function() dap().pause() end, "Pause" },
  { "<leader>dR", function() dap().restart() end, "Restart session" },
  { "<leader>dt", function() dap().terminate() end, "Terminate" },
  { "<leader>dq", function() dap().terminate() end, "Terminate" },
  { "<leader>dk", function() dap().up() end, "Stack frame up" },
  { "<leader>dj", function() dap().down() end, "Stack frame down" },
  { "<leader>du", function() require("dapui").toggle() end, "Toggle debug UI" },
  { "<leader>de", function() require("dapui").eval(nil, { enter = true }) end, "Evaluate expression", { "n", "x" } },
  { "<leader>ds", function() require("dapui").float_element("scopes", { enter = true }) end, "Scopes window" },
  { "<leader>dr", function() dap().repl.toggle() end, "Toggle REPL" },
  { "<F5>", function() dap().continue() end, "Debug: start / continue" },
  { "<F9>", set_and_save(function() dap().toggle_breakpoint() end), "Debug: toggle breakpoint" },
  { "<F10>", function() dap().step_over() end, "Debug: step over" },
  { "<F11>", function() dap().step_into() end, "Debug: step into" },
  { "<F12>", function() dap().step_out() end, "Debug: step out" },
}

function M.lazy_keys()
  return vim.tbl_map(function(entry) return { entry[1], entry[2], desc = entry[3], mode = entry[4] or "n" } end, M.list)
end

return M
