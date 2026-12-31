local M = {}
function M.setup()
  vim.keymap.set("n", "<C-h>", "<C-w>h", { desc = "Move to left split" })
  vim.keymap.set("n", "<C-j>", "<C-w>j", { desc = "Move to lower split" })
  vim.keymap.set("n", "<C-k>", "<C-w>k", { desc = "Move to upper split" })
  vim.keymap.set("n", "<C-l>", "<C-w>l", { desc = "Move to right split" })
  vim.api.nvim_create_autocmd("LspAttach", { group = vim.api.nvim_create_augroup("NorthstarLspKeymaps", { clear = true }), callback = function(ev)
    local function map(lhs, rhs, desc) vim.keymap.set("n", lhs, rhs, { buffer = ev.buf, desc = desc }) end
    map("gd", vim.lsp.buf.definition, "Go to definition"); map("gD", vim.lsp.buf.declaration, "Go to declaration"); map("gi", vim.lsp.buf.implementation, "Go to implementation"); map("K", vim.lsp.buf.hover, "Hover documentation")
    map("<leader>ca", vim.lsp.buf.code_action, "Code action"); map("<leader>rn", vim.lsp.buf.rename, "Rename symbol"); map("<leader>cd", vim.diagnostic.open_float, "Show line diagnostics")
    map("[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Previous diagnostic"); map("]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next diagnostic")
  end })
end
return M
