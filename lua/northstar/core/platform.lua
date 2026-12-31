local M = {}
M.is_windows = vim.fn.has("win32") == 1
M.is_mac = vim.fn.has("mac") == 1
M.is_linux = vim.fn.has("unix") == 1 and not M.is_mac
M.name = M.is_windows and "windows" or (M.is_mac and "macos" or "linux")
function M.prepare_path()
  if not M.is_windows then return end
  local git = vim.fn.exepath("git")
  if git ~= "" then
    local root = vim.fs.dirname(vim.fs.dirname(git))
    local bin = vim.fs.joinpath(root, "usr", "bin")
    if vim.uv.fs_stat(vim.fs.joinpath(bin, "sh.exe")) then vim.env.PATH = bin .. ";" .. (vim.env.PATH or "") end
  end
  local dirs = { vim.fs.joinpath(vim.env.LOCALAPPDATA or vim.fn.expand("~/AppData/Local"), "Programs", "D2"), "C:/Program Files/D2" }
  for _, dir in ipairs(dirs) do
    if vim.uv.fs_stat(vim.fs.joinpath(dir, "d2.exe")) then vim.env.PATH = dir .. ";" .. (vim.env.PATH or ""); break end
  end
end
return M
