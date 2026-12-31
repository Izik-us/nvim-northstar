-- nvim --headless -u NONE -l scripts/doctor.lua
vim.opt.rtp:prepend(vim.fn.getcwd())
vim.cmd("runtime plugin/health.vim")
vim.cmd("checkhealth northstar.core")
-- The report is filled in asynchronously.
local function report()
  return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
end
vim.wait(30000, function()
  return report():find("Northstar: desktop notifications", 1, true) ~= nil
end, 100)
vim.wait(200)
io.stdout:write(report(), "\n")
