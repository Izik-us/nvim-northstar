local util = require("northstar.features.debug.util")
local M = {}

--- The interpreter that runs *your* program: active venv, project venv, PATH.
function M.interpreter()
  local sub = util.is_windows and { "Scripts", "python.exe" } or { "bin", "python" }
  local roots = { vim.env.VIRTUAL_ENV, vim.env.CONDA_PREFIX }
  local project = util.root({ ".venv", "venv", "pyproject.toml", "setup.py", ".git" })
  vim.list_extend(roots, { vim.fs.joinpath(project, ".venv"), vim.fs.joinpath(project, "venv") })
  for _, base in pairs(roots) do
    local path = vim.fs.joinpath(base, unpack(sub))
    if vim.fn.executable(path) == 1 then return path end
  end
  return util.find_executable("python3", "python") or "python3"
end

local function adapter_command()
  local shim = util.find_executable("debugpy-adapter")
  if shim then return shim, {} end
  local python = M.interpreter()
  if vim.system({ python, "-c", "import debugpy" }):wait(10000).code == 0 then
    return python, { "-m", "debugpy.adapter" }
  end
end

function M.available()
  return adapter_command() ~= nil
end

function M.setup(dap)
  local function adapter(callback, config)
    if config.request == "attach" and (config.connect or config.port) then
      local target = config.connect or config
      callback({ type = "server", host = target.host or "127.0.0.1", port = assert(target.port, "attach needs a port") })
      return
    end
    local command, args = adapter_command()
    if not command then
      util.notify("debugpy is not installed. Run :MasonInstall debugpy.", vim.log.levels.ERROR)
      return
    end
    callback({ type = "executable", command = command, args = args, options = { source_filetype = "python" } })
  end
  dap.adapters.python = adapter
  dap.adapters.debugpy = adapter -- the name VS Code's launch.json uses

  local function launch(name, extra)
    return vim.tbl_extend("force", {
      type = "python",
      request = "launch",
      name = name,
      pythonPath = M.interpreter,
      cwd = "${workspaceFolder}",
      console = "internalConsole",
      justMyCode = true,
    }, extra)
  end

  dap.configurations.python = {
    launch("Python: current file", { program = "${file}" }),
    launch("Python: current file with arguments", { program = "${file}", args = util.input_args }),
    launch("Python: module", { module = function() return vim.fn.input("Module name: ") end }),
    launch("Python: pytest current file", { module = "pytest", args = { "${file}", "-q" }, justMyCode = false }),
    {
      type = "python",
      request = "attach",
      name = "Python: attach to debugpy (host:port)",
      connect = function()
        local value = vim.fn.input("Address: ", "127.0.0.1:5678")
        local host, port = value:match("^(.-):(%d+)$")
        return { host = host or "127.0.0.1", port = tonumber(port or value) }
      end,
    },
  }
end

return M
