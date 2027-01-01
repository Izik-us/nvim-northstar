local M = {}

function M.setup(user_config)
  local state = require("northstar.state")
  if state.initialized then return state end
  if vim.fn.has("nvim-0.13") ~= 1 then
    error("Northstar requires Neovim 0.13 or newer.")
  end

  local config = require("northstar.config").load(user_config)
  local theme = require("northstar.features.themes").resolve(config.ui.theme)
  if not theme then
    error("Northstar ui.theme must be one of: " .. table.concat(require("northstar.features.themes").themes, ", "))
  end
  config.ui.theme = theme
  if type(config.ui.transparent) ~= "boolean" then
    error("Northstar ui.transparent must be a boolean.")
  end

  state.config = config
  require("northstar.core.platform").prepare_path()
  require("northstar.core.options")
  require("northstar.core.bootstrap").setup()
  require("lazy").setup(require("northstar.plugins"), {
    lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json",
    checker = { enabled = false },
  })

  require("northstar.core.diagnostics").setup()
  require("northstar.core.keymaps").setup()
  require("northstar.core.autocmds").setup()
  require("northstar.core.commands").setup()

  if config.features.themes then
    require("northstar.features.themes").setup(config.ui)
  end
  if config.features.runner then
    require("northstar.features.runner").setup()
  end
  if config.features.nsoh then
    require("northstar.features.ai.nsoh").setup(config.nsoh)
  end
  if config.features.markdown then
    require("northstar.features.markdown").setup()
  end
  if config.features.projects then
    require("northstar.features.projects").setup()
  end
  if config.features.scientific then
    require("northstar.features.scientific").setup()
  end

  require("northstar.features.autosave").setup(config.autosave)
  require("northstar.utils.desktop").setup()
  require("northstar.dashboard").setup()
  state.initialized = true
  return state
end

return M
