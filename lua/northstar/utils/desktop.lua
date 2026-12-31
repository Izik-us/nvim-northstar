-- Operating-system notifications, for prompts that arrive while you are elsewhere.
local M = {}

local focused -- nil until the terminal reports a focus change

-- Single quotes only, and text arrives through the environment, so prompt
-- content is never interpreted as PowerShell.
local windows_script = table.concat({
  "$ErrorActionPreference = 'Stop'",
  "[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] > $null",
  "$xml = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)",
  "$text = $xml.GetElementsByTagName('text')",
  "$text.Item(0).AppendChild($xml.CreateTextNode($env:NORTHSTAR_TITLE)) > $null",
  "$text.Item(1).AppendChild($xml.CreateTextNode($env:NORTHSTAR_BODY)) > $null",
  "$app = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\\WindowsPowerShell\\v1.0\\powershell.exe'",
  "$toast = [Windows.UI.Notifications.ToastNotification]::new($xml)",
  "[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($app).Show($toast)",
}, "; ")

function M.backend()
  if vim.fn.has("win32") == 1 then
    return vim.fn.executable("powershell") == 1 and "powershell" or nil
  elseif vim.fn.has("mac") == 1 then
    return vim.fn.executable("osascript") == 1 and "osascript" or nil
  end
  return vim.fn.executable("notify-send") == 1 and "notify-send" or nil
end

local function settings()
  local config = require("northstar.state").config or {}
  return config.notifications or {}
end

--- @param force boolean? send even if Neovim has focus
function M.notify(title, body, force)
  local options = settings()
  if options.enabled == false then
    return false
  end
  if not force and options.when ~= "always" and focused == true then
    return false
  end
  local backend = M.backend()
  if not backend then
    return false
  end

  title = tostring(title)
  body = vim.fn.strcharpart((tostring(body):gsub("%s+", " ")), 0, 200)
  local argv, env
  if backend == "powershell" then
    argv = { "powershell", "-NoProfile", "-NonInteractive", "-Command", windows_script }
    env = { NORTHSTAR_TITLE = title, NORTHSTAR_BODY = body }
  elseif backend == "osascript" then
    argv = {
      "osascript", "-e", "on run argv",
      "-e", "display notification (item 2 of argv) with title (item 1 of argv)",
      "-e", "end run", title, body,
    }
  else
    argv = { "notify-send", "--", title, body }
  end

  local ok, err = pcall(vim.system, argv, { env = env, text = true }, function(result)
    if result.code ~= 0 then
      vim.schedule(function()
        vim.notify("Desktop notification failed: " .. vim.trim(result.stderr or ""), vim.log.levels.WARN)
      end)
    end
  end)
  if not ok then
    vim.notify("Desktop notification failed: " .. tostring(err), vim.log.levels.WARN)
  end
  return ok
end

function M.setup()
  local group = vim.api.nvim_create_augroup("NorthstarDesktopFocus", { clear = true })
  vim.api.nvim_create_autocmd({ "FocusGained", "FocusLost" }, {
    group = group,
    callback = function(event)
      focused = event.event == "FocusGained"
    end,
  })
  vim.api.nvim_create_user_command("NorthstarNotifyTest", function()
    if M.notify("Northstar", "Test notification: this is what an agent prompt looks like.", true) then
      vim.notify("Test notification sent.")
    else
      vim.notify("Desktop notifications are disabled or unavailable.", vim.log.levels.WARN)
    end
  end, { desc = "Send a test desktop notification" })
end

return M
