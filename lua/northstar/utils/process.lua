local M = {}
function M.run(argv, opts, callback)
  assert(type(argv) == "table" and #argv > 0, "argv must be a non-empty list")
  return vim.system(argv, opts or {}, callback)
end
return M
