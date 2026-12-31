local M = {}

function M.setup()
  vim.api.nvim_create_user_command("NorthstarProjects", function()
    if vim.fn.exists(":ProjectHub") == 2 then
      vim.cmd.ProjectHub()
    else
      vim.notify("ProjectHub is unavailable. Enable the projects feature and sync plugins.", vim.log.levels.WARN)
    end
  end, { desc = "Open the Northstar project hub" })

  vim.keymap.set("n", "<leader>p", "<cmd>NorthstarProjects<cr>", {
    desc = "Northstar projects",
  })
end

return M
