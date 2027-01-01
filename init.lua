-- Northstar Neovim distribution entry point.
local python = vim.fn.exepath("python3")
if python == "" then python = vim.fn.exepath("python") end
if python ~= "" then
  vim.g.python3_host_prog = python
end
-- Settings live in lua/northstar/defaults.lua. Override them in northstar.user.lua
-- beside this file; anything passed to setup() here would take priority over it.
require("northstar").setup()
