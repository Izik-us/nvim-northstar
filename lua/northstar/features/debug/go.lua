local util = require("northstar.features.debug.util")
local M = {}

function M.available()
  return util.find_executable("dlv") ~= nil
end

-- A package inside a module, otherwise the single file.
local function target()
  if vim.fs.root(0, "go.mod") then return vim.fn.expand("%:p:h") end
  return vim.fn.expand("%:p")
end

local function module_root()
  return vim.fs.root(0, "go.mod") or vim.fn.expand("%:p:h")
end

function M.setup(dap)
  dap.adapters.go = function(callback, config)
    local dlv = util.find_executable("dlv")
    if not dlv then
      util.notify("Delve is not installed. Run :MasonInstall delve.", vim.log.levels.ERROR)
      return
    end
    if config.request == "attach" and config.mode == "remote" then
      callback({ type = "server", host = config.host or "127.0.0.1", port = config.port or 2345 })
      return
    end
    callback({
      type = "server",
      port = "${port}",
      executable = { command = dlv, args = { "dap", "-l", "127.0.0.1:${port}" } },
      options = { initialize_timeout_sec = 20, max_retries = 120 },
    })
  end

  local function launch(name, mode, extra)
    return vim.tbl_extend("force",
      { type = "go", request = "launch", name = name, mode = mode, program = target, cwd = module_root,
        outputMode = "remote" }, extra or {})
  end
  dap.configurations.go = {
    launch("Go: debug package", "debug"),
    launch("Go: debug package with arguments", "debug", { args = util.input_args }),
    launch("Go: test package", "test"),
    { type = "go", request = "attach", name = "Go: attach to process", mode = "local",
      processId = function() return require("dap.utils").pick_process() end },
  }
end

return M
