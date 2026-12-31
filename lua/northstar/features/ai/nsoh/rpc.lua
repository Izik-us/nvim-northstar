-- Public transport boundary. The client owns process framing and lifecycle.
local M = {}

function M.call(method, params, callback)
  return require("northstar.features.ai.nsoh.client").rpc(method, params, callback)
end

function M.start()
  return require("northstar.features.ai.nsoh.client").start()
end

function M.stop()
  return require("northstar.features.ai.nsoh.client").stop()
end

function M.restart()
  return require("northstar.features.ai.nsoh.client").restart()
end

function M.status()
  return require("northstar.features.ai.nsoh.client").status()
end

return M
