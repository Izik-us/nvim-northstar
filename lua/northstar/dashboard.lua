local M = {}

local DASHBOARD_NAME = "northstar://dashboard"
local NS = vim.api.nvim_create_namespace("NorthstarDashboard")
local refresh_timer
local starfall_guard

-- 5x7 pixel glyphs. make_banner packs two pixel rows into each text row with
-- half-block characters, so the pixels stay close to square.
local FONT = {
  N = { "#...#", "##..#", "##..#", "#.#.#", "#..##", "#..##", "#...#" },
  O = { ".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###." },
  R = { "####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#" },
  T = { "#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.." },
  H = { "#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#" },
  S = { ".####", "#....", "#....", ".###.", "....#", "....#", "####." },
  A = { ".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#" },
}

local function display_width(value)
  return vim.fn.strdisplaywidth(value)
end

local function center(value, width)
  local spare = math.max(0, width - display_width(value))
  return string.rep(" ", math.floor(spare / 2)) .. value
end

local function pad(value, width)
  local spare = math.max(0, width - display_width(value))
  return value .. string.rep(" ", spare)
end

local function make_banner()
  local rows = {}
  for top = 1, 7, 2 do
    local glyphs = {}
    for letter in ("NORTHSTAR"):gmatch(".") do
      local upper, lower = FONT[letter][top], FONT[letter][top + 1] or "....."
      local cells = {}
      for column = 1, 5 do
        local u = upper:sub(column, column) == "#"
        local l = lower:sub(column, column) == "#"
        cells[column] = (u and l) and "█" or u and "▀" or l and "▄" or " "
      end
      glyphs[#glyphs + 1] = table.concat(cells)
    end
    rows[#rows + 1] = table.concat(glyphs, " ")
  end
  return rows
end

local function human_bytes(bytes)
  if type(bytes) ~= "number" or bytes < 0 then return "unavailable" end
  local units = { "B", "KB", "MB", "GB", "TB" }
  local value, index = bytes, 1
  while value >= 1024 and index < #units do
    value, index = value / 1024, index + 1
  end
  return string.format(index == 1 and "%.0f %s" or "%.1f %s", value, units[index])
end

local function format_uptime(seconds)
  if type(seconds) ~= "number" or seconds < 0 then return "unavailable" end
  local days = math.floor(seconds / 86400)
  local hours = math.floor((seconds % 86400) / 3600)
  local minutes = math.floor((seconds % 3600) / 60)
  if days > 0 then return string.format("%dd %dh %dm", days, hours, minutes) end
  if hours > 0 then return string.format("%dh %dm", hours, minutes) end
  return string.format("%dm", minutes)
end

local function run_wait(command, timeout)
  local ok, process = pcall(vim.system, command, { text = true })
  if not ok or not process then return nil end
  local waited, result = pcall(function() return process:wait(timeout) end)
  if not waited then return nil end
  return result
end

local function safe_uv_number(uv, names)
  for _, name in ipairs(names) do
    local fn = uv[name]
    if type(fn) == "function" then
      local ok, value = pcall(fn)
      if ok and type(value) == "number" and value >= 0 then
        return value
      end
    end
  end
  return nil
end

local function memory_info(uv)
  -- luv exposes get_total_memory/get_free_memory. Older builds may expose
  -- totalmem/freemem, so support both spellings and guard every call.
  local total = safe_uv_number(uv, { "get_total_memory", "totalmem" })
  local free = safe_uv_number(uv, { "get_free_memory", "freemem" })

  -- Windows fallback: use the operating system's physical-memory counters.
  if vim.fn.has("win32") == 1 and (not total or not free) then
    local script = [[$m=Get-CimInstance Win32_OperatingSystem; if ($m) { '{0}|{1}' -f ([int64]$m.FreePhysicalMemory*1KB),([int64]$m.TotalVisibleMemorySize*1KB) }]]
    local result = run_wait({ "powershell", "-NoProfile", "-NonInteractive", "-Command", script }, 1800)
    local free_text, total_text
    if result and result.code == 0 and result.stdout then
      free_text, total_text = result.stdout:match("(%d+)|(%d+)")
    end
    if free_text and total_text then
      free, total = tonumber(free_text), tonumber(total_text)
    end
  end

  if not total or not free or total <= 0 then
    return nil, nil, nil
  end
  free = math.min(free, total)
  return total, free, math.max(0, total - free)
end

local function windows_cpu_load()
  -- Windows has no POSIX 1/5/15-minute load average. Report the real
  -- instantaneous processor load instead, with an accurate label.
  local script = [[$c=Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average; if ($null -ne $c.Average) { [math]::Round($c.Average,0) }]]
  local result = run_wait({ "powershell", "-NoProfile", "-NonInteractive", "-Command", script }, 1800)
  local value = result and result.code == 0 and result.stdout and result.stdout:match("(%d+)")
  return value and (value .. "% CPU") or "unavailable"
end

local function system_info()
  local uv = vim.uv or vim.loop
  local cpu = {}
  if uv.cpu_info then
    local ok, result = pcall(uv.cpu_info)
    if ok and type(result) == "table" then cpu = result end
  end

  local total_mem, free_mem, used_mem = memory_info(uv)
  local load_label, load = "LOAD AVG", "unavailable"
  if vim.fn.has("win32") == 1 then
    load_label, load = "CPU LOAD", windows_cpu_load()
  elseif type(uv.loadavg) == "function" then
    local ok, values = pcall(uv.loadavg)
    if ok and type(values) == "table" and type(values[1]) == "number" then
      load = string.format("%.2f  %.2f  %.2f", values[1], values[2], values[3])
    end
  end

  local uname = uv.os_uname and uv.os_uname() or {}
  local hostname = uv.os_gethostname and uv.os_gethostname() or "unknown host"
  local os_name = (uname.sysname or jit and jit.os or "Unknown OS")
  local os_release = uname.release or ""
  local cpu_model = cpu[1] and cpu[1].model or "CPU model unavailable"
  local cpu_count = #cpu > 0 and tostring(#cpu) or "unknown"

  return {
    { "HOST", hostname },
    { "OS", (os_name .. " " .. os_release):gsub("%s+$", "") },
    { "CPU", cpu_model },
    { "CORES", cpu_count .. " logical" },
    { load_label, load },
    { "MEMORY", total_mem and (human_bytes(used_mem) .. " / " .. human_bytes(total_mem)) or "unavailable" },
    { "FREE RAM", free_mem and human_bytes(free_mem) or "unavailable" },
    { "UPTIME", uv.uptime and format_uptime(uv.uptime()) or "unavailable" },
  }
end

local function disk_info()
  local cwd = vim.fn.getcwd()
  if vim.fn.has("win32") == 1 then
    local drive = cwd:match("^(%a:)") or (vim.env.SystemDrive or "C:")
    local escaped = drive:gsub("'", "''")
    local script = string.format(
      "$d=Get-CimInstance Win32_LogicalDisk -Filter \"DeviceID='%s'\"; if ($d) { '{0}|{1}' -f $d.FreeSpace,$d.Size }",
      escaped
    )
    local result = run_wait({ "powershell", "-NoProfile", "-NonInteractive", "-Command", script }, 900)
    local free, total
    if result and result.stdout then free, total = result.stdout:match("(%d+)|(%d+)") end
    if free and total then return human_bytes(tonumber(free)) .. " free / " .. human_bytes(tonumber(total)) end
    return "unavailable"
  end

  local result = run_wait({ "df", "-Pk", cwd }, 900)
  local line = result and result.stdout and result.stdout:match("[^\n]+\n([^\n]+)")
  if line then
    local total, used, free = line:match("%S+%s+(%d+)%s+(%d+)%s+(%d+)")
    if total and free then
      return human_bytes(tonumber(free) * 1024) .. " free / " .. human_bytes(tonumber(total) * 1024)
    end
  end
  return "unavailable"
end

local function project_root()
  local cwd = vim.fn.getcwd()
  return vim.fs.root(cwd, { ".git", ".hg", ".svn" }) or cwd
end

local function git_info(root)
  if vim.fn.executable("git") ~= 1 then return "Git executable not found", "" end
  local result = run_wait({ "git", "-C", root, "status", "--short", "--branch" }, 700)
  if not result or result.code ~= 0 then return "Not a Git repository", "" end
  local lines = vim.split(vim.trim(result.stdout or ""), "\n", { trimempty = true })
  local branch = (lines[1] or ""):gsub("^##%s*", "")
  local changes = math.max(0, #lines - 1)
  return branch ~= "" and branch or "branch unavailable", tostring(changes) .. " changed files"
end

local function recent_files(limit)
  local result = {}
  local seen = {}
  for _, path in ipairs(vim.v.oldfiles or {}) do
    if #result >= limit then break end
    if type(path) == "string" and path ~= "" and vim.fn.filereadable(path) == 1 and not seen[path] then
      seen[path] = true
      result[#result + 1] = vim.fn.fnamemodify(path, ":~:.")
    end
  end
  if #result == 0 then result[1] = "No recent files yet" end
  return result
end

local function plugin_info()
  local ok, lazy = pcall(require, "lazy")
  if not ok or not lazy.stats then return "Plugin statistics unavailable" end
  local stats_ok, stats = pcall(lazy.stats)
  if not stats_ok or type(stats) ~= "table" then return "Plugin statistics unavailable" end
  local total = 0
  local config_ok, config = pcall(require, "lazy.core.config")
  if config_ok and config.plugins then
    for _ in pairs(config.plugins) do total = total + 1 end
  end
  return string.format("%d / %d loaded  |  startup %.0f ms", stats.loaded or 0, total, stats.startuptime or 0)
end

local function dashboard_lines()
  -- The left column is exactly as wide as the banner; the right column starts
  -- just past it and keeps its full width.
  local banner = make_banner()
  if vim.o.columns < display_width(banner[1]) + 2 then banner = { "N O R T H S T A R" } end
  local width = math.max(60, math.min(vim.o.columns - 4, 127))
  local gap = 4
  local left_width = math.min(53, width)
  local left, right = {}, {}

  left[#left + 1] = ""
  for _, line in ipairs(banner) do left[#left + 1] = center(line, left_width) end
  left[#left + 1] = center("NEOVIM ENGINEERING DISTRIBUTION", left_width)
  left[#left + 1] = ""
  left[#left + 1] = "SYSTEM"
  for _, item in ipairs(system_info()) do
    local label, value = item[1], item[2]
    local max_value = math.max(8, left_width - math.max(8, #label) - 1)
    if display_width(value) > max_value then value = vim.fn.strcharpart(value, 0, max_value - 1) .. "…" end
    left[#left + 1] = string.format("%-8s %s", label, value)
  end
  left[#left + 1] = string.format("%-8s %s", "DISK", disk_info())
  left[#left + 1] = ""
  left[#left + 1] = "RUNTIME"
  left[#left + 1] = "DATE     " .. os.date("%a %d %b %Y  %H:%M:%S")
  local version = vim.version()
  left[#left + 1] = string.format("NVIM     %d.%d.%d", version.major, version.minor, version.patch)
  left[#left + 1] = "PROFILE  " .. tostring((require("northstar.state").config or {}).profile or "unknown")
  left[#left + 1] = ""
  left[#left + 1] = "NORTHSTAR // BUILT FOR ENGINEERING"

  right[#right + 1] = ""
  right[#right + 1] = "QUICK ACTIONS"
  right[#right + 1] = "  [e]  New file       [f]  Find files"
  right[#right + 1] = "  [g]  Search text    [r]  Recent files"
  right[#right + 1] = "  [c]  Edit config    [L]  Plugin manager"
  right[#right + 1] = "  [p]  Project hub    [h]  Health check"
  right[#right + 1] = "  [s]  Restore session [q]  Quit"
  right[#right + 1] = ""
  right[#right + 1] = "RECENT FILES"
  for _, file in ipairs(recent_files(6)) do right[#right + 1] = "  " .. file end
  right[#right + 1] = ""
  right[#right + 1] = "CURRENT PROJECT"
  local root = project_root()
  right[#right + 1] = "  " .. vim.fn.fnamemodify(root, ":~")
  local branch, changes = git_info(root)
  right[#right + 1] = "  GIT  " .. branch .. "  |  " .. changes
  right[#right + 1] = ""
  right[#right + 1] = "PLUGIN RUNTIME"
  right[#right + 1] = "  " .. plugin_info()
  right[#right + 1] = ""
  right[#right + 1] = "Starfall ambient animation is active"
  right[#right + 1] = "  <leader>ss toggles the starfield"

  local content = {}
  if width < 115 then
    for _, line in ipairs(left) do content[#content + 1] = "  " .. line end
    content[#content + 1] = ""
    for _, line in ipairs(right) do content[#content + 1] = "  " .. line end
  else
    local height = math.max(#left, #right)
    for row = 1, height do
      content[#content + 1] = "  " .. pad(left[row] or "", left_width) .. string.rep(" ", gap) .. (right[row] or "")
    end
  end

  local vertical = math.max(0, math.floor((vim.o.lines - #content - 2) / 2) - 1)
  local lines = {}
  for _ = 1, vertical do lines[#lines + 1] = "" end
  vim.list_extend(lines, content)
  -- The left column opens with one blank line, then the banner.
  return lines, { first = vertical + 2, last = vertical + 1 + #banner }
end

local function set_highlights()
  vim.api.nvim_set_hl(0, "NorthstarDashboardBanner", { fg = "#6d94ff", bold = true })
  vim.api.nvim_set_hl(0, "NorthstarDashboardHeading", { fg = "#7dd3fc", bold = true })
  vim.api.nvim_set_hl(0, "NorthstarDashboardLabel", { fg = "#67e8f9", bold = true })
  vim.api.nvim_set_hl(0, "NorthstarDashboardKey", { fg = "#ff9b85", bold = true })
  vim.api.nvim_set_hl(0, "NorthstarDashboardMuted", { fg = "#94a3b8" })
  vim.api.nvim_set_hl(0, "NorthstarDashboardValue", { fg = "#dbeafe" })
end

local function render(buf)
  if not vim.api.nvim_buf_is_valid(buf) then return end
  local lines, banner_rows = dashboard_lines()
  vim.bo[buf].readonly = false
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.api.nvim_buf_clear_namespace(buf, NS, 0, -1)
  vim.bo[buf].modified = false
  vim.bo[buf].modifiable = false
  vim.bo[buf].readonly = true

  for i, line in ipairs(lines) do
    if line:find("SYSTEM", 1, true) or line:find("RUNTIME", 1, true)
      or line:find("QUICK ACTIONS", 1, true) or line:find("RECENT FILES", 1, true)
      or line:find("CURRENT PROJECT", 1, true) or line:find("PLUGIN RUNTIME", 1, true) then
      vim.api.nvim_buf_add_highlight(buf, NS, "NorthstarDashboardHeading", i - 1, 0, -1)
    end
    if line:find("NORTHSTAR //", 1, true) then
      vim.api.nvim_buf_add_highlight(buf, NS, "NorthstarDashboardMuted", i - 1, 0, -1)
    end
    if line:find("[e]", 1, true) or line:find("[f]", 1, true) or line:find("[g]", 1, true) then
      vim.api.nvim_buf_add_highlight(buf, NS, "NorthstarDashboardKey", i - 1, 0, -1)
    end
  end
  for row = banner_rows.first, banner_rows.last do
    vim.api.nvim_buf_add_highlight(buf, NS, "NorthstarDashboardBanner", row - 1, 0, -1)
  end
end

local function stop_refresh()
  if refresh_timer then
    refresh_timer:stop()
    refresh_timer:close()
    refresh_timer = nil
  end
end

local function start_refresh(buf)
  stop_refresh()
  refresh_timer = (vim.uv or vim.loop).new_timer()
  refresh_timer:start(15000, 15000, vim.schedule_wrap(function()
    if vim.api.nvim_buf_is_valid(buf) and vim.api.nvim_get_current_buf() == buf then
      render(buf)
    else
      stop_refresh()
    end
  end))
end

local function run_command(command)
  local ok, err = pcall(vim.cmd, command)
  if not ok then vim.notify("Northstar action failed: " .. tostring(err), vim.log.levels.WARN) end
end

local function map(buf, lhs, rhs, description)
  vim.keymap.set("n", lhs, rhs, { buffer = buf, silent = true, desc = description })
end

local function ensure_starfall()
  local ok, engine = pcall(require, "starfall.engine")
  if ok and type(engine.is_active) == "function" then
    local active_ok, active = pcall(engine.is_active)
    if active_ok and active then return end
  end
  if vim.fn.exists(":StarfallStart") == 2 then
    pcall(vim.cmd, "StarfallStart")
  end
end

local function start_starfall_guard(buf)
  if starfall_guard then
    starfall_guard:stop()
    starfall_guard:close()
    starfall_guard = nil
  end
  local uv = vim.uv or vim.loop
  starfall_guard = uv.new_timer()
  -- Starfall has its own exclusions and can be stopped by a command or
  -- plugin lifecycle event. While the Northstar dashboard is visible, keep
  -- reasserting Start only if Starfall's engine reports itself stopped.
  starfall_guard:start(0, 1000, vim.schedule_wrap(function()
    if not vim.api.nvim_buf_is_valid(buf) then
      if starfall_guard then starfall_guard:stop(); starfall_guard:close(); starfall_guard = nil end
      return
    end
    local dashboard_visible = false
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
        dashboard_visible = true
        break
      end
    end
    if dashboard_visible then ensure_starfall() end
  end))
end

function M.open()
  local existing = vim.fn.bufnr(DASHBOARD_NAME)
  local buf = existing ~= -1 and existing or vim.api.nvim_create_buf(false, true)
  if existing == -1 then vim.api.nvim_buf_set_name(buf, DASHBOARD_NAME) end

  vim.api.nvim_set_current_buf(buf)
  -- Starfall deliberately ignores non-normal buftypes. Keep this as a
  -- protected, ephemeral normal buffer so the dashboard can be animated.
  vim.bo[buf].buftype = ""
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].filetype = "northstar-dashboard"
  vim.bo[buf].modifiable = false
  vim.wo[0][0].cursorline = false
  vim.wo[0][0].list = false
  vim.wo[0][0].spell = false
  vim.wo[0][0].number = false
  vim.wo[0][0].relativenumber = false
  vim.wo[0][0].signcolumn = "no"
  vim.wo[0][0].wrap = false

  set_highlights()
  render(buf)

  map(buf, "<leader>ss", ensure_starfall, "Keep Starfall running on dashboard")
  map(buf, "q", function() run_command("qa") end, "Quit Neovim")
  map(buf, "e", function() vim.cmd.enew() end, "New file")
  map(buf, "f", function() run_command("Telescope find_files") end, "Find files")
  map(buf, "g", function() run_command("Telescope live_grep") end, "Search text")
  map(buf, "r", function() run_command("Telescope oldfiles") end, "Recent files")
  map(buf, "c", function()
    local init_file = vim.fs.joinpath(vim.fn.stdpath("config"), "init.lua")
    vim.cmd("edit " .. vim.fn.fnameescape(init_file))
  end, "Edit config")
  map(buf, "L", function() run_command("Lazy") end, "Plugin manager")
  map(buf, "p", function() run_command("NorthstarProjects") end, "Project hub")
  map(buf, "h", function() run_command("NorthstarHealth") end, "Health check")
  map(buf, "s", function() run_command("NorthstarSessionRestore") end, "Restore session")
  map(buf, "<CR>", function() run_command("Telescope find_files") end, "Find files")

  start_refresh(buf)
  ensure_starfall()
  start_starfall_guard(buf)
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      stop_refresh()
      if starfall_guard then
        starfall_guard:stop()
        starfall_guard:close()
        starfall_guard = nil
      end
    end,
  })
end

-- Public diagnostic accessors are useful to health checks and automated tests.
function M.system_info()
  return system_info()
end

function M.disk_info()
  return disk_info()
end

function M.setup()
  vim.api.nvim_create_user_command("NorthstarDashboard", M.open, {
    desc = "Open the Northstar startup dashboard",
  })
  vim.keymap.set("n", "<leader>h", M.open, { desc = "Northstar dashboard" })

  local session_path = vim.fs.joinpath(vim.fn.stdpath("data"), "northstar-session.vim")
  vim.api.nvim_create_user_command("NorthstarSessionSave", function()
    vim.cmd("mksession! " .. vim.fn.fnameescape(session_path))
    vim.notify("Northstar session saved.", vim.log.levels.INFO)
  end, { desc = "Save the current Northstar session" })
  vim.api.nvim_create_user_command("NorthstarSessionRestore", function()
    if vim.fn.filereadable(session_path) ~= 1 then
      vim.notify("No saved Northstar session.", vim.log.levels.WARN)
      return
    end
    -- silent! so a leftover scratch buffer (such as a health report) cannot abort the restore.
    vim.cmd("silent! source " .. vim.fn.fnameescape(session_path))
  end, { desc = "Restore the saved Northstar session" })

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("NorthstarSession", { clear = true }),
    callback = function()
      if vim.fn.argc() == 0 and vim.bo[0].filetype ~= "northstar-dashboard" then
        vim.cmd("mksession! " .. vim.fn.fnameescape(session_path))
      end
    end,
  })

  local empty_start = vim.fn.argc() == 0 and vim.api.nvim_buf_get_name(0) == ""
    and vim.bo[0].buftype == "" and vim.api.nvim_buf_line_count(0) <= 1
    and (vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] or "") == ""
  if empty_start then M.open() end
end

return M
