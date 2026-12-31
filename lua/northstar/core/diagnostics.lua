local M = {}
function M.setup()
  vim.diagnostic.config({ severity_sort = true, update_in_insert = false, underline = true, signs = true, virtual_text = { spacing = 2, prefix = "●" }, float = { border = "rounded", source = "if_many" } })
end
return M
