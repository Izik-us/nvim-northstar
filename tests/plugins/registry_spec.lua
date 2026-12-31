local registry = require("northstar.plugins.registry")

local function names(config)
  local result = {}
  for _, spec in ipairs(registry.build(config)) do result[spec[1]] = true end
  return result
end

local core = names(require("northstar.config").load({ profile = "core" }))
assert(core["shaunsingh/moonlight.nvim"])
assert(core["RedEye-Developers/starfall.nvim"])
assert(not core["saghen/blink.cmp"])
assert(not core["neovim/nvim-lspconfig"])
assert(not core["akinsho/toggleterm.nvim"])
assert(not core["phantumblade/projecthub.nvim"])
assert(not core["blackhat-7/vellum.nvim"])

local developer = names(require("northstar.config").load({ profile = "developer" }))
assert(developer["saghen/blink.cmp"])
assert(developer["neovim/nvim-lspconfig"])
assert(developer["akinsho/toggleterm.nvim"])
assert(developer["phantumblade/projecthub.nvim"])
assert(developer["blackhat-7/vellum.nvim"])

local minimal = names(require("northstar.config").load({
  profile = "developer",
  features = { projects = false, markdown = false, runner = false },
}))
assert(not minimal["phantumblade/projecthub.nvim"])
assert(not minimal["blackhat-7/vellum.nvim"])
assert(not minimal["akinsho/toggleterm.nvim"])
print("plugin registry tests passed")
