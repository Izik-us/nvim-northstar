local util = require("northstar.features.debug.util")
local same = function(a, b) assert(vim.deep_equal(a, b), vim.inspect(a)) end
same(util.split_args([[a "b c" 'd e' "" f]]), { "a", "b c", "d e", "", "f" })
same(util.split_args("   "), {})

local keymaps = require("northstar.features.debug.keymaps")
local seen = {}
for _, entry in ipairs(keymaps.list) do
  assert(not seen[entry[1]], "duplicate debug key " .. entry[1])
  seen[entry[1]] = true
  assert(type(entry[2]) == "function" and type(entry[3]) == "string")
end
assert(#keymaps.lazy_keys() == #keymaps.list)
print("debug unit tests passed")
