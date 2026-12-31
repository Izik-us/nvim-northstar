local M = {}
local tools = { "git", "python", "python3", "node", "npm", "cargo", "rustc", "gcc", "g++", "clang", "clangd", "d2", "nsoh", "pwsh", "powershell", "bash" }
function M.detect()
  local found = {}
  for _, name in ipairs(tools) do local path = vim.fn.exepath(name); if path ~= "" then found[name] = path end end
  return found
end
function M.has(name) return vim.fn.executable(name) == 1 end
return M
