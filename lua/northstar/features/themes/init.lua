-- Tokyo Night (folke/tokyonight.nvim) is Northstar's theme; "moon" is the default.
local M = {}

M.themes = { "tokyonight-moon", "tokyonight-storm", "tokyonight-night", "tokyonight-day" }

local current = "tokyonight-moon"
local transparent = true

--- Accept older configuration values and reject unknown ones.
function M.resolve(name)
  if name == nil or name == "moonlight" or name == "tokyonight" then return "tokyonight-moon" end
  if vim.tbl_contains(M.themes, name) then return name end
end

function M.style()
  return (current:gsub("^tokyonight%-", ""))
end

function M.load(name, is_transparent)
  current = assert(M.resolve(name), "unknown Northstar theme: " .. tostring(name))
  transparent = is_transparent
  require("tokyonight").setup({
    style = M.style(),
    transparent = transparent,
    terminal_colors = true,
    styles = {
      comments = { italic = true },
      keywords = { italic = true },
      sidebars = transparent and "transparent" or "dark",
      floats = transparent and "transparent" or "dark",
    },
  })
  vim.cmd.colorscheme(current)
end

local function apply(name, is_transparent)
  -- Remove the overrides before reloading, so they are not copied onto the new colours.
  require("northstar.core.transparency").off()
  M.load(name, is_transparent)
  if is_transparent then require("northstar.core.transparency").apply() end
end

local function notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "Northstar Theme" })
end

function M.setup(ui)
  current = assert(M.resolve(ui.theme), "unknown Northstar theme: " .. tostring(ui.theme))
  transparent = ui.transparent ~= false

  vim.api.nvim_create_user_command("NorthstarTheme", function(args)
    if args.args == "" then return notify("Active Northstar theme: " .. current) end
    local name = M.resolve(args.args)
    if not name then
      return notify("Available themes: " .. table.concat(M.themes, ", "), vim.log.levels.ERROR)
    end
    apply(name, transparent)
    notify("Northstar theme: " .. name)
  end, { nargs = "?", complete = function() return M.themes end, desc = "Show or switch the Northstar theme" })

  vim.api.nvim_create_user_command("NorthstarTransparent", function(args)
    if args.args ~= "" and args.args ~= "on" and args.args ~= "off" then
      return notify("Usage: NorthstarTransparent [on|off]", vim.log.levels.ERROR)
    end
    local value = args.args == "on" or (args.args == "" and not transparent)
    apply(current, value)
    notify("Northstar transparent background: " .. (value and "on" or "off"))
  end, { nargs = "?", complete = function() return { "on", "off" } end, desc = "Toggle the transparent background" })

  if transparent then require("northstar.core.transparency").apply() end
end

return M
