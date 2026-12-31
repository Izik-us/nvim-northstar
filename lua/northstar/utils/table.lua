local M = {}
function M.merge(...) return vim.tbl_deep_extend("force", ...) end
function M.contains(list, value) for _, item in ipairs(list) do if item == value then return true end end return false end
return M
