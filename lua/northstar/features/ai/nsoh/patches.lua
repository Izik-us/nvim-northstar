-- Public patch lifecycle boundary. Safety and confirmation remain in the client.
local M = {}

function M.review(id)
  return require("northstar.features.ai.nsoh.client").patch(id)
end

function M.list()
  return require("northstar.features.ai.nsoh.client").patches()
end

function M.diffview(id)
  return require("northstar.features.ai.nsoh.client").diffview(id)
end

function M.apply(id)
  return require("northstar.features.ai.nsoh.client").apply(id)
end

function M.undo()
  return require("northstar.features.ai.nsoh.client").undo()
end

return M
