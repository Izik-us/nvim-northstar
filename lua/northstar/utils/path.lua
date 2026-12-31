local M = {}
function M.normalize(path) return vim.fs.normalize(path) end
function M.join(...) return vim.fs.joinpath(...) end
function M.exists(path) return vim.uv.fs_stat(path) ~= nil end
return M
