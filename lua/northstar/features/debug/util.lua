-- Shared helpers for debug adapters and launch configurations.
local M = {}

M.is_windows = vim.fn.has("win32") == 1
M.exe_suffix = M.is_windows and ".exe" or ""

function M.notify(message, level)
  vim.notify(message, level or vim.log.levels.INFO, { title = "Northstar Debug" })
end

--- First executable found: a Mason shim, then anything on PATH.
function M.find_executable(...)
  local mason = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "bin")
  for _, name in ipairs({ ... }) do
    local shim = vim.fs.joinpath(mason, name .. (M.is_windows and ".cmd" or ""))
    if vim.fn.executable(shim) == 1 then return shim end
    local found = vim.fn.exepath(name)
    if found ~= "" then return found end
  end
end

--- Project root for the current buffer.
function M.root(markers)
  return vim.fs.root(0, markers or { ".git", ".vscode" }) or vim.fn.getcwd()
end

--- Prompt for a command line and split it into argv, honouring quotes.
function M.split_args(line)
  local args, current, quote, started = {}, {}, nil, false
  for char in (line or ""):gmatch(".") do
    if quote then
      if char == quote then quote = nil else current[#current + 1] = char end
    elseif char == '"' or char == "'" then
      quote, started = char, true
    elseif char:match("%s") then
      if started then args[#args + 1] = table.concat(current) end
      current, started = {}, false
    else
      current[#current + 1] = char
      started = true
    end
  end
  if started then args[#args + 1] = table.concat(current) end
  return args
end

function M.input_args()
  return M.split_args(vim.fn.input("Program arguments: "))
end

--- Run a build command. On failure the output goes to the quickfix list.
---@return boolean ok, string stdout
function M.build(argv, cwd)
  -- Kept short: a long command line would stop the session at a "Press ENTER" prompt.
  M.notify("Building with " .. vim.fs.basename(argv[1]) .. "…")
  vim.cmd.redraw()
  local result = vim.system(argv, { cwd = cwd, text = true }):wait(300000)
  if result.code == 0 then return true, result.stdout or "" end
  vim.fn.setqflist({}, "r", {
    title = "Debug build",
    lines = vim.split((result.stderr or "") .. (result.stdout or ""), "\n", { trimempty = true }),
  })
  vim.cmd("botright copen")
  M.notify("Build failed; see the quickfix list.", vim.log.levels.ERROR)
  return false, ""
end

return M
