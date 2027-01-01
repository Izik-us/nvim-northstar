-- Breakpoints survive restarts. One JSON file per project under stdpath("state").
local M = {}

local store -- { [absolute path] = { {line, condition, hit, log}, ... } }
local store_path
local restored = {}

local function path_for_project()
  local root = vim.fs.root(vim.fn.getcwd(), ".git") or vim.fn.getcwd()
  local dir = vim.fs.joinpath(vim.fn.stdpath("state"), "northstar", "breakpoints")
  return vim.fs.joinpath(dir, vim.fn.sha256(root):sub(1, 16) .. ".json")
end

local function load()
  if store then return store end
  store_path = path_for_project()
  store = {}
  local file = io.open(store_path, "r")
  if file then
    local ok, value = pcall(vim.json.decode, file:read("*a"), { luanil = { object = true, array = true } })
    file:close()
    if ok and type(value) == "table" then store = value end
  end
  return store
end

--- Record what is set in loaded buffers, keeping entries for unopened files.
function M.save()
  if not package.loaded["dap"] then return end
  load()
  local current = require("dap.breakpoints").get()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" and name ~= "" and (restored[name] or current[buf]) then
      local entries = {}
      for _, bp in ipairs(current[buf] or {}) do
        entries[#entries + 1] = { line = bp.line, condition = bp.condition, hit = bp.hitCondition, log = bp.logMessage }
      end
      store[name] = #entries > 0 and entries or nil
    end
  end
  vim.fn.mkdir(vim.fs.dirname(store_path), "p")
  local file, err = io.open(store_path, "w")
  if not file then
    vim.notify("Could not save breakpoints: " .. tostring(err), vim.log.levels.WARN)
    return
  end
  file:write(next(store) and vim.json.encode(store) or "{}")
  file:close()
end

function M.restore(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" or restored[name] then return end
  restored[name] = true
  local entries = load()[name]
  if not entries then return end
  local breakpoints = require("dap.breakpoints")
  local count = vim.api.nvim_buf_line_count(buf)
  for _, bp in ipairs(entries) do
    if bp.line <= count then
      breakpoints.set({ condition = bp.condition, hit_condition = bp.hit, log_message = bp.log }, buf, bp.line)
    end
  end
end

function M.clear()
  require("dap").clear_breakpoints()
  load()
  for name in pairs(store) do store[name] = nil end
  M.save()
end

function M.setup()
  local group = vim.api.nvim_create_augroup("NorthstarBreakpoints", { clear = true })
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    callback = function(event) vim.schedule(function()
      if vim.api.nvim_buf_is_valid(event.buf) then M.restore(event.buf) end
    end) end,
  })
  vim.api.nvim_create_autocmd({ "BufWritePost", "BufUnload", "VimLeavePre" }, { group = group, callback = M.save })
  -- Scheduled: nvim-dap can be loaded from BufReadPre, when the buffer is still
  -- empty and every saved line number would look out of range.
  vim.schedule(function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" then M.restore(buf) end
    end
  end)
end

return M
