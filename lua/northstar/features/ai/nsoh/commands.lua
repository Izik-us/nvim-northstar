-- Command registration is owned by the NSOH client to preserve its existing
-- command contracts. This module provides a stable integration entry point.
local M = {}

function M.setup(options)
  return require("northstar.features.ai.nsoh.client").setup(options)
end

return M
