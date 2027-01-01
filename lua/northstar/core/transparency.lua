local M = {}

local augroup = "NorthstarTransparency"
local winhighlight = table.concat({
  "Normal:NorthstarTransparentNormal",
  "NormalNC:NorthstarTransparentNormalNC",
  "NormalFloat:NorthstarTransparentNormalFloat",
  "FloatBorder:NorthstarTransparentFloatBorder",
  "StatusLine:NorthstarTransparentStatusLine",
  "StatusLineNC:NorthstarTransparentStatusLineNC",
  "TabLine:NorthstarTransparentTabLine",
  "TabLineFill:NorthstarTransparentTabLineFill",
  "WinBar:NorthstarTransparentWinBar",
  "WinBarNC:NorthstarTransparentWinBarNC",
  "Pmenu:NorthstarTransparentPmenu",
}, ",")

local global_groups = {
  "Normal",
  "NormalNC",
  "NormalFloat",
  "FloatBorder",
  "StatusLine",
  "StatusLineNC",
  "TabLine",
  "TabLineFill",
  "WinBar",
  "WinBarNC",
  "Pmenu",
  "PopupNotification",
  "EndOfBuffer",
  "SignColumn",
  "FoldColumn",
  "ColorColumn",
  "MsgArea",
  "MsgSeparator",
  "WinSeparator",
  "VertSplit",
  "LineNr",
  "LineNrAbove",
  "LineNrBelow",
  "CursorLineNr",
  "NonText",
  "Whitespace",
  "SpecialKey",
  "Conceal",
  "NormalSB",
  "DiagnosticVirtualTextError",
  "DiagnosticVirtualTextWarn",
  "DiagnosticVirtualTextInfo",
  "DiagnosticVirtualTextHint",
  "DiagnosticFloatingError",
  "DiagnosticFloatingWarn",
  "DiagnosticFloatingInfo",
  "DiagnosticFloatingHint",
}

local transparent_groups = {
  "NorthstarTransparentNormal",
  "NorthstarTransparentNormalNC",
  "NorthstarTransparentNormalFloat",
  "NorthstarTransparentFloatBorder",
  "NorthstarTransparentStatusLine",
  "NorthstarTransparentStatusLineNC",
  "NorthstarTransparentTabLine",
  "NorthstarTransparentTabLineFill",
  "NorthstarTransparentWinBar",
  "NorthstarTransparentWinBarNC",
  "NorthstarTransparentPmenu",
}

local plugin_prefixes = {
  "Telescope",
  "NeoTree",
  "NvimTree",
  "WhichKey",
  "ToggleTerm",
  "DapUI",
  "BufferLine",
  "Lualine",
  "Notify",
  "Noice",
  "Snacks",
  "ProjectHub",
  "Atlas",
  "Codediff",
  "FzfLua",
  "Xmap",
  "Vellum",
  "Tuna",
  "Mason",
  "Lazy",
  "Cmp",
  "Blink",
  "Mini",
  "RenderMarkdown",
  "GitSigns",
  "Diffview",
  "Neogit",
  "Trouble",
}

-- Backgrounds that carry meaning (what is selected, matched or changed) stay.
local keep = { "Sel", "Cursor", "Match", "Current", "Diff", "Visual", "Search", "Button", "Added", "Deleted", "Changed" }

local function meaningful(name)
  for _, word in ipairs(keep) do
    if name:find(word, 1, true) then return true end
  end
  return false
end

local function transparent_group(name)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
  if not ok then
    vim.api.nvim_set_hl(0, name, {})
    return
  end
  local copy = {}
  for key, value in pairs(hl) do
    copy[key] = value
  end
  copy.default = nil
  copy.bg = -1
  vim.api.nvim_set_hl(0, name, copy)
end

local function apply_winhighlight()
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    vim.api.nvim_set_option_value("winhighlight", winhighlight, { win = win })
  end
end

function M.apply_plugin_highlights()
  local ok, groups = pcall(vim.api.nvim_get_hl, 0, {})
  if not ok then
    return
  end
  for name in pairs(groups) do
    for _, prefix in ipairs(plugin_prefixes) do
      if name:find(prefix, 1, true) == 1 and not meaningful(name) then
        transparent_group(name)
        break
      end
    end
  end
end

function M.apply()
  vim.o.termguicolors = true

  for _, name in ipairs(global_groups) do
    transparent_group(name)
  end
  for _, name in ipairs(transparent_groups) do
    transparent_group(name)
  end
  for _, name in ipairs(transparent_groups) do
    local source = name:gsub("^NorthstarTransparent", "")
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = source, link = false })
    if ok then
      local copy = {}
      for key, value in pairs(hl) do
        copy[key] = value
      end
      copy.default = nil
      copy.bg = -1
      vim.api.nvim_set_hl(0, name, copy)
    else
      vim.api.nvim_set_hl(0, name, {})
    end
  end

  M.apply_plugin_highlights()
  apply_winhighlight()

  vim.api.nvim_create_augroup(augroup, { clear = true })
  vim.api.nvim_create_autocmd({
    "WinEnter",
    "WinNew",
    "BufWinEnter",
    "TabEnter",
    "VimEnter",
    "VimResized",
    "InsertEnter",
    "BufReadPre",
    "BufWritePre",
  }, {
    group = augroup,
    callback = function()
      vim.schedule(function()
        apply_winhighlight()
        M.apply_plugin_highlights()
      end)
    end,
  })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = augroup,
    callback = function()
      vim.schedule(function()
        M.apply()
      end)
    end,
  })
  vim.api.nvim_create_autocmd("User", {
    group = augroup,
    pattern = "LazyLoad",
    callback = function()
      vim.schedule(M.apply_plugin_highlights)
    end,
  })
end

--- Stop overriding highlights. The caller reloads the colorscheme afterwards.
function M.off()
  pcall(vim.api.nvim_del_augroup_by_name, augroup)
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    vim.api.nvim_set_option_value("winhighlight", "", { win = win })
  end
end

return M
