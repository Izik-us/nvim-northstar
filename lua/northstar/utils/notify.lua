local M = {}
function M.info(msg) vim.notify(tostring(msg), vim.log.levels.INFO, { title = "Northstar" }) end
function M.warn(msg) vim.notify(tostring(msg), vim.log.levels.WARN, { title = "Northstar" }) end
function M.error(msg) vim.notify(tostring(msg), vim.log.levels.ERROR, { title = "Northstar" }) end
return M
