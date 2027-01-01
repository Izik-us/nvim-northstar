-- Structural validation; run with `nvim --headless -u NONE -l scripts/validate.lua`.
vim.opt.rtp:prepend(vim.fn.getcwd())
package.path = vim.fn.getcwd() .. "/lua/?.lua;" .. vim.fn.getcwd() .. "/lua/?/init.lua;" .. package.path

local required = {
  "northstar",
  "northstar.config",
  "northstar.core.platform",
  "northstar.core.health",
  "northstar.plugins.registry",
  "northstar.features.ai.nsoh",
  "northstar.features.ai.nsoh.rpc",
  "northstar.features.ai.nsoh.panel",
  "northstar.features.ai.nsoh.patches",
  "northstar.features.runner.platform",
  "northstar.features.projects",
  "northstar.features.scientific",
}

for _, name in ipairs(required) do
  local ok, err = pcall(require, name)
  if not ok then error("Failed to load " .. name .. ": " .. tostring(err)) end
end

local config = require("northstar.config").load({ profile = "core" })
local specs = require("northstar.plugins.registry").build(config)
for _, spec in ipairs(specs) do
  assert(type(spec[1]) == "string", "Plugin spec has no repository identifier")
end

print("Northstar structural validation passed")
