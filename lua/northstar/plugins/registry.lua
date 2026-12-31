local modules = {
  { name = "ui" },
  { name = "navigation", feature = "developer" },
  { name = "completion", feature = "developer" },
  { name = "treesitter", feature = "developer" },
  { name = "lsp", feature = "developer" },
  { name = "formatting", feature = "developer" },
  { name = "debugging", feature = "developer" },
  { name = "git", feature = "developer" },
  { name = "terminal", feature = "runner" },
  { name = "productivity", feature = "developer" },
  { name = "markdown", feature = "markdown" },
}

local M = {}

local function enabled(features, feature)
  if not feature then return true end
  return features[feature] == true
end

function M.build(config)
  assert(type(config) == "table" and type(config.features) == "table",
    "Northstar plugin registry requires a resolved configuration")
  local specs = {}
  for _, entry in ipairs(modules) do
    if enabled(config.features, entry.feature) then
      vim.list_extend(specs, require("northstar.plugins." .. entry.name))
    end
  end

  -- ProjectHub lives in the navigation group, so add it alone when the
  -- projects feature is on without the developer plugin set.
  if config.features.projects and not config.features.developer then
    for _, spec in ipairs(require("northstar.plugins.navigation")) do
      if spec[1] == "phantumblade/projecthub.nvim" then specs[#specs + 1] = spec end
    end
  end

  if not config.features.projects then
    specs = vim.tbl_filter(function(spec)
      return spec[1] ~= "phantumblade/projecthub.nvim"
    end, specs)
  end
  return specs
end

return M
