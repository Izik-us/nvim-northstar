-- JavaScript and TypeScript on Node through vscode-js-debug.
local util = require("northstar.features.debug.util")
local M = {}

function M.server_path()
  local candidates = {
    vim.env.NORTHSTAR_JS_DEBUG or "",
    vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "packages", "js-debug-adapter", "js-debug", "src", "dapDebugServer.js"),
  }
  for _, path in ipairs(candidates) do
    if path ~= "" and vim.uv.fs_stat(path) then return path end
  end
end

function M.available()
  return M.server_path() ~= nil and vim.fn.executable("node") == 1
end

local filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" }

-- js-debug runs a parent session that asks for a child per process.
local function server(callback)
  local path = M.server_path()
  if not path or vim.fn.executable("node") ~= 1 then
    util.notify("js-debug needs Node and :MasonInstall js-debug-adapter.", vim.log.levels.ERROR)
    return
  end
  callback({
    type = "server",
    host = "127.0.0.1",
    port = "${port}",
    executable = { command = "node", args = { path, "${port}", "127.0.0.1" } },
    options = { max_retries = 120 },
  })
end

function M.setup(dap)
  dap.adapters["pwa-node"] = server
  dap.adapters.node = function(callback, config)
    config.type = "pwa-node"
    server(callback)
  end

  local function launch(name, extra)
    return vim.tbl_extend("force", {
      type = "pwa-node",
      request = "launch",
      name = name,
      program = "${file}",
      cwd = "${workspaceFolder}",
      sourceMaps = true,
      console = "internalConsole",
      skipFiles = { "<node_internals>/**" },
    }, extra or {})
  end

  for _, filetype in ipairs(filetypes) do
    local configurations = {
      launch("Node: current file"),
      launch("Node: current file with arguments", { args = util.input_args }),
      {
        type = "pwa-node",
        request = "attach",
        name = "Node: attach to --inspect process",
        processId = function() return require("dap.utils").pick_process() end,
        cwd = "${workspaceFolder}",
        skipFiles = { "<node_internals>/**" },
      },
    }
    if filetype:match("^typescript") then
      table.insert(configurations, 1, launch("TypeScript: current file (tsx)", {
        runtimeExecutable = function()
          local local_tsx = vim.fs.joinpath(util.root({ "package.json", ".git" }), "node_modules", ".bin", "tsx")
          if vim.fn.executable(local_tsx) == 1 then return local_tsx end
          return util.find_executable("tsx") or "node"
        end,
      }))
    end
    dap.configurations[filetype] = configurations
  end
end

return M
