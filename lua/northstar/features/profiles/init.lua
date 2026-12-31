local M = {}
function M.resolve(name)
  local ok, profile = pcall(require, "northstar.profiles." .. (name or "developer"))
  if not ok then error("Unknown Northstar profile: " .. tostring(name)) end
  local resolved = {
    name = profile.name or name or "developer",
    features = vim.deepcopy(profile.features or {}),
  }
  if profile.extends then
    local parent = M.resolve(profile.extends)
    resolved.features = vim.tbl_deep_extend("force", parent.features, resolved.features)
  end
  return resolved
end
return M
