local M = {}

function M.is_powershell(is_windows, shell)
  shell = (shell or ""):lower()
  return is_windows and (shell:match("powershell") ~= nil or shell:match("pwsh") ~= nil)
end

function M.quote(value, is_windows, powershell)
  value = tostring(value)
  if is_windows and powershell then
    return "'" .. value:gsub("'", "''") .. "'"
  elseif is_windows then
    return '"' .. value:gsub('"', '""') .. '"'
  end
  return vim.fn.shellescape(value)
end

function M.with_directory(command, directory, is_windows, powershell)
  local dir = M.quote(directory, is_windows, powershell)
  if is_windows and powershell then return "Set-Location " .. dir .. "; " .. command end
  if is_windows then return "cd /d " .. dir .. " && " .. command end
  return "cd " .. dir .. " && " .. command
end

function M.compile_then_run(compile, run, is_windows, powershell)
  if is_windows and powershell then
    return compile .. "; if ($LASTEXITCODE -eq 0) { " .. run .. " }"
  end
  return compile .. " && " .. run
end

return M
