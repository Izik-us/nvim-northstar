-- Saves modified file buffers shortly after you stop editing, and when you leave
-- them. Undo history is untouched: `u` still works, and the result is saved again.
local M = {}

local group_name = "NorthstarAutosave"
local skipped_filetypes = { gitcommit = true, gitrebase = true }
local options = { enabled = true, delay = 1000 }
local timer

-- What the file looked like when the buffer last read or wrote it.
local function stamp(path)
  local stat = vim.uv.fs_stat(path)
  if not stat then return "missing" end
  return string.format("%d.%d:%d", stat.mtime.sec, stat.mtime.nsec, stat.size)
end

local function remember(buf)
  if not vim.api.nvim_buf_is_valid(buf) then return end
  local path = vim.api.nvim_buf_get_name(buf)
  if path == "" then return end
  vim.b[buf].northstar_stamp = stamp(path)
  vim.b[buf].northstar_conflict_warned = nil
end

local function eligible(buf)
  if not vim.api.nvim_buf_is_loaded(buf) then return false end
  local bo = vim.bo[buf]
  local path = vim.api.nvim_buf_get_name(buf)
  return bo.modified and bo.modifiable and not bo.readonly and bo.buftype == ""
    and path ~= "" and not path:match("^%a[%w+.-]+://")
    and not skipped_filetypes[bo.filetype]
    and vim.fn.isdirectory(vim.fs.dirname(path)) == 1
end

local function save(buf)
  if not eligible(buf) then return end
  local path = vim.api.nvim_buf_get_name(buf)
  local known = vim.b[buf].northstar_stamp
  -- Never overwrite a file that another program (Git, NSOH, another editor)
  -- changed or deleted, and leave that decision to you.
  if known and known ~= stamp(path) then
    if not vim.b[buf].northstar_conflict_warned then
      vim.b[buf].northstar_conflict_warned = true
      vim.notify("Autosave skipped " .. vim.fn.fnamemodify(path, ":~:.")
        .. ": it changed on disk. Use :e! to reload or :w! to overwrite.", vim.log.levels.WARN)
    end
    return
  end
  -- The formatter checks this flag, so only your own :w reformats.
  vim.b[buf].northstar_autosaving = true
  local ok, err = pcall(vim.api.nvim_buf_call, buf, function()
    vim.cmd("silent lockmarks update")
  end)
  if vim.api.nvim_buf_is_valid(buf) then vim.b[buf].northstar_autosaving = nil end
  if not ok then
    vim.notify("Autosave failed: " .. tostring(err), vim.log.levels.ERROR)
  end
end

function M.save_all()
  if not options.enabled then return end
  local typing = vim.api.nvim_get_mode().mode:match("^[iR]") ~= nil
  local current = vim.api.nvim_get_current_buf()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if not (typing and buf == current) then save(buf) end
  end
end

local function schedule()
  if not options.enabled then return end
  timer:stop()
  timer:start(options.delay, 0, vim.schedule_wrap(M.save_all))
end

function M.set_enabled(value)
  options.enabled = value
  if not value then timer:stop() else schedule() end
  vim.notify("Autosave " .. (value and "on" or "off"))
end

function M.setup(user)
  options = vim.tbl_extend("force", options, user or {})
  timer = timer or vim.uv.new_timer()
  local group = vim.api.nvim_create_augroup(group_name, { clear = true })

  vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile", "BufWritePost", "BufFilePost", "FileChangedShellPost" }, {
    group = group,
    callback = function(event)
      -- After a "changed on disk" warning the buffer still holds your version,
      -- so keep the old stamp and leave the file alone.
      if event.event == "FileChangedShellPost" and vim.bo[event.buf].modified then return end
      remember(event.buf)
    end,
  })
  vim.api.nvim_create_autocmd({ "TextChanged", "InsertLeave" }, {
    group = group,
    callback = schedule,
  })
  vim.api.nvim_create_autocmd({ "BufLeave", "FocusLost" }, {
    group = group,
    nested = true, -- let the write notify LSP, Git signs and so on
    callback = function(event)
      if options.enabled then save(event.buf) end
      if event.event == "FocusLost" then M.save_all() end
    end,
  })

  vim.api.nvim_create_user_command("NorthstarAutosave", function(args)
    local action = args.args ~= "" and args.args or "toggle"
    if action == "on" then M.set_enabled(true)
    elseif action == "off" then M.set_enabled(false)
    elseif action == "toggle" then M.set_enabled(not options.enabled)
    else vim.notify("Autosave is " .. (options.enabled and "on" or "off")) end
  end, {
    nargs = "?",
    complete = function() return { "on", "off", "toggle", "status" } end,
    desc = "Turn autosave on or off",
  })
  vim.keymap.set("n", "<leader>ua", "<cmd>NorthstarAutosave<cr>", { desc = "Toggle autosave" })
end

return M
