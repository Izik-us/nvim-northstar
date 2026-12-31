local M = {}

function M.setup(ui)
  local theme = ui.theme or "moonlight"
  local transparent = ui.transparent ~= false

  vim.api.nvim_create_user_command("NorthstarTheme", function(args)
    if args.args == "" then
      vim.notify("Active Northstar theme: " .. theme, vim.log.levels.INFO, { title = "Northstar Theme" })
      return
    end
    if args.args ~= "moonlight" then
      vim.notify("Northstar currently supports only the moonlight theme.", vim.log.levels.ERROR)
      return
    end
    vim.cmd.colorscheme("moonlight")
    if transparent then
      require("northstar.core.transparency").apply()
    end
    vim.notify("Northstar theme: moonlight", vim.log.levels.INFO, { title = "Northstar Theme" })
  end, {
    nargs = "?",
    complete = function()
      return { "moonlight" }
    end,
    desc = "Show or switch the Northstar theme",
  })

  vim.api.nvim_create_user_command("NorthstarTransparent", function(args)
    local value = transparent
    if args.args == "on" then
      value = true
    elseif args.args == "off" then
      value = false
    elseif args.args ~= "" then
      vim.notify("Usage: NorthstarTransparent [on|off]", vim.log.levels.ERROR)
      return
    else
      value = not transparent
    end
    transparent = value
    if value then
      require("northstar.core.transparency").apply()
    else
      require("northstar.core.transparency").off(theme)
    end
    vim.notify("Northstar transparent background: " .. (value and "on" or "off"), vim.log.levels.INFO, {
      title = "Northstar Theme",
    })
  end, {
    nargs = "?",
    complete = function()
      return { "on", "off" }
    end,
    desc = "Toggle or set the transparent Northstar background",
  })

  if transparent then
    require("northstar.core.transparency").apply()
  else
    vim.g.moonlight_disable_background = false
  end
end

return M
