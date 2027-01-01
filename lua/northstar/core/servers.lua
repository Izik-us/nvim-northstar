-- Language servers Northstar enables. Ones that need a toolchain are only
-- installed where that toolchain exists.
local M = {}

function M.list()
  local function has(name) return vim.fn.executable(name) == 1 end
  local servers = { "lua_ls", "ruff", "clangd", "rust_analyzer" }
  if has("python3") or has("python") then servers[#servers + 1] = "basedpyright" end
  if has("go") then servers[#servers + 1] = "gopls" end
  if has("node") then vim.list_extend(servers, { "ts_ls", "bashls" }) end
  return servers
end

return M
