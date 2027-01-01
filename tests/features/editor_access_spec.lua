-- Agent requests that execute or overwrite must be authorised.
local client = require("northstar.features.ai.nsoh.client")
local dispatch = client._editor_dispatch
client.setup({ keymaps = false, editor_access = "deny" })
for method, params in pairs({
  command = { command = "let g:northstar_escaped = 1" },
  lua = { code = "vim.g.northstar_escaped = 1" },
  write_buffer = { content = "x" },
  terminal = { command = "echo hi" },
}) do
  local ok, err = pcall(dispatch, method, params)
  assert(not ok and tostring(err):find("disabled"), method .. " was not blocked")
end
assert(vim.g.northstar_escaped == nil)
assert(not pcall(dispatch, "diffview", { args = "x\nlet g:northstar_escaped = 1" }))
assert(pcall(dispatch, "buffers", {}), "read-only requests must still work")

local confirm = vim.fn.confirm
vim.fn.confirm = function() return 2 end
client.setup({ keymaps = false })
assert(not pcall(dispatch, "lua", { code = "return 1" }), "a denied prompt must block")
vim.fn.confirm = function() return 1 end
assert(dispatch("lua", { code = "return 1" }).value == 1)
vim.fn.confirm = confirm
print("editor access tests passed")
