-- Run with: nvim --headless -u NONE -l tests/run.lua
vim.opt.rtp:prepend(vim.fn.getcwd())
package.path = vim.fn.getcwd() .. "/lua/?.lua;" .. vim.fn.getcwd() .. "/lua/?/init.lua;" .. package.path

local tests = {
  "tests/features/debug_spec.lua",
  "tests/features/theme_spec.lua",
  "tests/features/editor_access_spec.lua",
  "tests/core/config_spec.lua",
  "tests/plugins/registry_spec.lua",
  "tests/platform/runner_spec.lua",
  "tests/integration/nsoh_contract_spec.lua",
  "tests/features/dashboard_spec.lua",
}

for _, path in ipairs(tests) do
  local chunk, err = loadfile(path)
  assert(chunk, err)
  chunk()
end
print("Northstar test suite passed")
