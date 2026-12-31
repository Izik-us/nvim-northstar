local M = {}

function M.setup()
  vim.api.nvim_create_user_command("NorthstarMarkdownPreview", function()
    if vim.bo.filetype ~= "markdown" then
      vim.notify("Open a Markdown buffer first.", vim.log.levels.WARN)
      return
    end
    if vim.fn.exists(":Vellum") == 2 then
      vim.cmd.Vellum()
    else
      vim.notify("Vellum is unavailable. Run :Lazy sync.", vim.log.levels.WARN)
    end
  end, { desc = "Preview the current Markdown document" })
end

return M
