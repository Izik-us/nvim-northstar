local rpc = require("northstar.features.ai.nsoh.rpc")
local panel = require("northstar.features.ai.nsoh.panel")
local patches = require("northstar.features.ai.nsoh.patches")

for _, name in ipairs({ "call", "start", "stop", "restart", "status" }) do
  assert(type(rpc[name]) == "function", "missing NSOH RPC API: " .. name)
end
for _, name in ipairs({ "open", "toggle_float", "terminal" }) do
  assert(type(panel[name]) == "function", "missing NSOH panel API: " .. name)
end
for _, name in ipairs({ "review", "list", "diffview", "apply", "undo" }) do
  assert(type(patches[name]) == "function", "missing NSOH patch API: " .. name)
end
print("NSOH integration boundary tests passed")
