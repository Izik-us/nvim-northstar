-- Run with: nvim --headless -u NONE -l tests/run.lua
local tests = {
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
