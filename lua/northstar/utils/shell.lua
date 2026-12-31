local M = {}
function M.quote(value) return vim.fn.shellescape(tostring(value)) end
function M.executable(name) local path = vim.fn.exepath(name); return path ~= "" and path or nil end
return M
