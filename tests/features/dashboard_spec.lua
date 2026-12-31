local dashboard = require("northstar.dashboard")
local rows = dashboard.system_info()
assert(type(rows) == "table" and #rows >= 5)
local seen = {}
for _, row in ipairs(rows) do
  assert(type(row) == "table" and type(row[1]) == "string" and type(row[2]) == "string")
  seen[row[1]] = true
end
assert(seen.HOST and seen.OS and seen.CPU and seen.MEMORY and seen["FREE RAM"])
assert(type(dashboard.disk_info()) == "string")
print("dashboard system-data tests passed")
