local M = {}

local tools = {
  { "git", "required" },
  { "rg", "recommended" },
  { "python" }, { "python3" }, { "node" }, { "cargo" }, { "rustc" },
  { "gcc" }, { "g++" }, { "clangd" }, { "fd" }, { "d2" },
}

-- Run through :checkhealth northstar.core (or :NorthstarHealth).
function M.check()
  local health = vim.health
  local state = require("northstar.state")
  local config = state.config or require("northstar.config").load()
  local version = vim.version()

  health.start("Northstar")
  local label = string.format("Neovim %d.%d.%d", version.major, version.minor, version.patch)
  if vim.fn.has("nvim-0.13") == 1 then
    health.ok(label)
  else
    health.error(label .. " is too old; 0.13 or newer is required")
  end
  health.info("Platform: " .. require("northstar.core.platform").name)
  health.info("Profile: " .. tostring(config.profile))
  for name, enabled in vim.spairs(config.features or {}) do
    health.info("Feature " .. name .. ": " .. (enabled and "on" or "off"))
  end

  health.start("Northstar: tools")
  for _, tool in ipairs(tools) do
    local name, level = tool[1], tool[2]
    local path = vim.fn.exepath(name)
    if path ~= "" then
      health.ok(name .. ": " .. path)
    elseif level == "required" then
      health.error(name .. " not found on PATH")
    elseif level == "recommended" then
      health.warn(name .. " not found on PATH (project text search needs it)")
    else
      health.info(name .. " not found (optional)")
    end
  end

  health.start("Northstar: debugging")
  if not (config.features and config.features.developer) then
    health.info("disabled in this profile")
  else
    for _, row in ipairs(require("northstar.features.debug").report()) do
      if row[2] then health.ok(row[1]) else health.info(row[1] .. ": adapter not available") end
    end
  end
  if vim.fn.executable("tree-sitter") == 1 then
    health.ok("tree-sitter CLI found")
  else
    health.warn("tree-sitter CLI not found; parsers cannot be built", { "Run :MasonInstall tree-sitter-cli" })
  end

  health.start("Northstar: plugins")
  local ok, lazy = pcall(require, "lazy")
  if ok then
    local missing = {}
    for _, plugin in ipairs(lazy.plugins()) do
      if not plugin._.installed then
        missing[#missing + 1] = plugin.name
      end
    end
    if #missing == 0 then
      health.ok("all plugins are installed")
    else
      health.warn("not installed: " .. table.concat(missing, ", "), { "Run :Lazy restore" })
    end
  else
    health.info("lazy.nvim is not loaded in this session, so plugins were not checked")
  end

  health.start("Northstar: NSOH")
  if not (config.features and config.features.nsoh) then
    health.info("disabled in this profile")
  else
    local command = config.nsoh.command
    local executable = type(command) == "table" and command[1] or command
    if executable and vim.fn.executable(executable) == 1 then
      health.ok("executable: " .. vim.fn.exepath(executable))
    else
      health.warn("executable not found: " .. tostring(executable))
    end
    health.info("panel style: " .. tostring(config.nsoh.panel_style))
  end

  health.start("Northstar: desktop notifications")
  local settings = config.notifications or {}
  if settings.enabled == false then
    health.info("disabled")
  else
    local backend = require("northstar.utils.desktop").backend()
    if backend then
      health.ok("backend: " .. backend .. " (run :NorthstarNotifyTest to confirm one appears)")
    else
      health.warn("no desktop notification backend found")
    end
  end
end

return M
