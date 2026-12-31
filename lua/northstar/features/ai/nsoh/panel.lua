-- Public presentation boundary for the NSOH client.
local M = {}

function M.open()
  return require("northstar.features.ai.nsoh.client").panel()
end

function M.toggle_float()
  return require("northstar.features.ai.nsoh.client").toggle_float()
end

function M.terminal()
  return require("northstar.features.ai.nsoh.client").terminal()
end

return M
