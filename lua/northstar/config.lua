local defaults = require("northstar.defaults")
local M = {}

local function load_user_file()
  local path = vim.fs.joinpath(vim.fn.stdpath("config"), "northstar.user.lua")
  if vim.fn.filereadable(path) ~= 1 then return {}, path end
  local chunk, load_err = loadfile(path)
  if not chunk then error("Northstar user config syntax error: " .. tostring(load_err)) end
  local ok, value = pcall(chunk)
  if not ok then error("Northstar user config failed: " .. tostring(value)) end
  if value == nil then value = {} end
  if type(value) ~= "table" then
    error("Northstar user config must return a table: " .. path)
  end
  return value, path
end

function M.user_config_path()
  return vim.fs.joinpath(vim.fn.stdpath("config"), "northstar.user.lua")
end

function M.load(user)
  assert(user == nil or type(user) == "table", "Northstar setup options must be a table")
  local file_config = load_user_file()
  local supplied = vim.tbl_deep_extend("force", file_config, user or {})
  local profile_name = supplied.profile or defaults.profile
  local profile = require("northstar.features.profiles").resolve(profile_name)
  local config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), supplied)
  config.profile = profile.name
  config.features = vim.tbl_deep_extend("force", {}, profile.features, file_config.features or {}, (user or {}).features or {})
  return config
end

return M
