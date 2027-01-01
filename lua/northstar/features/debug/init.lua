-- Northstar's debugger: one module per language family, loaded with nvim-dap.
--   util.lua         executables, build steps, argument parsing
--   python.lua       debugpy
--   native.lua       C / C++ / Rust (codelldb, lldb-dap, GDB)
--   go.lua           Delve
--   javascript.lua   vscode-js-debug (JavaScript / TypeScript)
--   breakpoints.lua  persistence
--   keymaps.lua      mappings
--   ui.lua           dap-ui, signs, virtual text
local util = require("northstar.features.debug.util")
local M = {}

M.languages = { "python", "native", "go", "javascript" }

function M.options()
  local config = require("northstar.state").config or require("northstar.defaults")
  return vim.tbl_deep_extend("force", vim.deepcopy(require("northstar.defaults").debug), config.debug or {})
end

--- Mason adapters worth installing on this machine: only for toolchains present.
function M.adapters_to_install()
  local wanted = {}
  local function add(condition, name) if condition then wanted[#wanted + 1] = name end end
  add(vim.fn.executable("python3") == 1 or vim.fn.executable("python") == 1, "python")
  add(true, "codelldb")
  add(vim.fn.executable("go") == 1, "delve")
  add(vim.fn.executable("node") == 1, "js")
  return wanted
end

--- Which backends are usable right now (used by :checkhealth).
function M.report()
  local native = require("northstar.features.debug.native").backend(M.options().native_backend)
  return {
    { "Python (debugpy)", require("northstar.features.debug.python").available() },
    { "C/C++/Rust (" .. (native or "codelldb, lldb-dap or GDB 14+") .. ")", native ~= nil },
    { "Go (Delve)", require("northstar.features.debug.go").available() },
    { "JavaScript/TypeScript (js-debug)", require("northstar.features.debug.javascript").available() },
  }
end

function M.setup()
  local dap = require("dap")
  local options = M.options()
  for _, language in ipairs(M.languages) do
    require("northstar.features.debug." .. language).setup(dap, options)
  end
  -- Let .vscode/launch.json entries apply to the matching filetypes.
  local ok, vscode = pcall(require, "dap.ext.vscode")
  if ok then
    for type_name, filetypes in pairs({
      cppdbg = { "c", "cpp", "rust" }, codelldb = { "c", "cpp", "rust" }, lldb = { "c", "cpp", "rust" },
      node = { "javascript", "typescript" }, ["pwa-node"] = { "javascript", "typescript" },
      debugpy = { "python" }, python = { "python" }, go = { "go" },
    }) do
      vscode.type_to_filetypes[type_name] = filetypes
    end
  end

  require("northstar.features.debug.ui").setup(dap, options)
  if options.persist_breakpoints then require("northstar.features.debug.breakpoints").setup() end

  vim.api.nvim_create_user_command("NorthstarDebugInfo", function()
    local lines = { "Debug adapters:" }
    for _, row in ipairs(M.report()) do
      lines[#lines + 1] = string.format("  %s %s", row[2] and "ready  " or "missing", row[1])
    end
    util.notify(table.concat(lines, "\n"))
  end, { desc = "Show which debug adapters are usable" })
end

return M
