local M = {}

function M.setup(options)
  local defaults = require("northstar.defaults").nsoh
  local config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), options or {})
  -- Keep client ownership of command registration and JSON-lines lifecycle,
  -- while exposing transport, panel and patch APIs through dedicated modules.
  require("northstar.features.ai.nsoh.commands").setup(config)
  return M
end

function M.rpc()
  return require("northstar.features.ai.nsoh.rpc")
end

function M.panel()
  return require("northstar.features.ai.nsoh.panel")
end

function M.patches()
  return require("northstar.features.ai.nsoh.patches")
end

return M
