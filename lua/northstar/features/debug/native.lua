-- C, C++ and Rust through CodeLLDB, lldb-dap or GDB's built-in DAP server.
local util = require("northstar.features.debug.util")
local M = {}

local function gdb_supports_dap()
  if vim.fn.executable("gdb") ~= 1 then return false end
  local first = (vim.system({ "gdb", "--version" }, { text = true }):wait(5000).stdout or ""):match("^[^\n]*")
  local major = tonumber((first or ""):match("(%d+)%.%d+[%d%.%-]*%s*$"))
  return major ~= nil and major >= 14
end

--- The backend to use, in order of preference.
---@return string? name, table? adapter
function M.backend(preferred)
  local candidates = {
    codelldb = function()
      local path = util.find_executable("codelldb")
      return path and { type = "server", port = "${port}", executable = { command = path, args = { "--port", "${port}" } } }
    end,
    ["lldb-dap"] = function()
      local path = util.find_executable("lldb-dap", "lldb-dap-20", "lldb-dap-19", "lldb-dap-18", "lldb-vscode")
      return path and { type = "executable", command = path }
    end,
    gdb = function()
      return gdb_supports_dap() and { type = "executable", command = "gdb", args = { "-i", "dap", "--quiet" } }
    end,
  }
  local order = { "codelldb", "lldb-dap", "gdb" }
  if preferred and candidates[preferred] then table.insert(order, 1, preferred) end
  for _, name in ipairs(order) do
    local adapter = candidates[name]()
    if adapter then return name, adapter end
  end
end

--- Compile the current C/C++ file with debug information into Northstar's cache.
function M.compile_current()
  local dap = require("dap")
  local source = vim.fn.expand("%:p")
  local is_c = vim.bo.filetype == "c"
  local compiler = util.find_executable(is_c and "gcc" or "g++", is_c and "clang" or "clang++")
  if not compiler then
    util.notify("No C/C++ compiler found on PATH.", vim.log.levels.ERROR)
    return dap.ABORT
  end
  vim.cmd("silent update")
  local dir = vim.fs.joinpath(vim.fn.stdpath("cache"), "northstar", "debug-builds")
  vim.fn.mkdir(dir, "p")
  local output = vim.fs.joinpath(dir,
    vim.fn.fnamemodify(source, ":t:r") .. "-" .. vim.fn.sha256(source):sub(1, 8) .. util.exe_suffix)
  local ok = util.build({ compiler, "-g", "-O0", is_c and "-std=c17" or "-std=c++20", source, "-o", output },
    vim.fs.dirname(source))
  return ok and output or dap.ABORT
end

--- Build the Rust target and return the executable path.
function M.build_rust()
  local dap = require("dap")
  vim.cmd("silent update")
  local manifest = vim.fs.find("Cargo.toml", { path = vim.fn.expand("%:p:h"), upward = true })[1]
  if not manifest then
    local source = vim.fn.expand("%:p")
    local dir = vim.fs.joinpath(vim.fn.stdpath("cache"), "northstar", "debug-builds")
    vim.fn.mkdir(dir, "p")
    local output = vim.fs.joinpath(dir, vim.fn.fnamemodify(source, ":t:r") .. util.exe_suffix)
    local ok = util.build({ "rustc", "-g", source, "-o", output }, vim.fs.dirname(source))
    return ok and output or dap.ABORT
  end
  local ok, stdout = util.build({ "cargo", "build", "--message-format=json" }, vim.fs.dirname(manifest))
  if not ok then return dap.ABORT end
  local binaries = {}
  for line in stdout:gmatch("[^\n]+") do
    local decoded, message = pcall(vim.json.decode, line)
    if decoded and message.reason == "compiler-artifact" and type(message.executable) == "string" then
      binaries[#binaries + 1] = message.executable
    end
  end
  if #binaries == 0 then
    util.notify("Cargo produced no executable.", vim.log.levels.ERROR)
    return dap.ABORT
  end
  if #binaries == 1 then return binaries[1] end
  local labels = { "Select a binary:" }
  for i, path in ipairs(binaries) do labels[#labels + 1] = i .. ". " .. vim.fs.basename(path) end
  return binaries[vim.fn.inputlist(labels)] or dap.ABORT
end

local function pick_program()
  local path = vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
  if path == "" then return require("dap").ABORT end
  return path
end

local function has_breakpoint(frame)
  local path = frame.source and frame.source.path
  local buf = path and vim.fn.bufnr(path) or -1
  if buf < 0 then return false end
  for _, bp in ipairs(require("dap.breakpoints").get(buf)[buf] or {}) do
    if bp.line == frame.line then return true end
  end
  return false
end

-- GDB before 16 starts the program as soon as it sees `launch`, so a short
-- program can finish before its breakpoints arrive. We pause it at main, let
-- the breakpoints be applied, then resume without bothering the user.
function M.patch_gdb(dap)
  dap.listeners.after.initialize.northstar_gdb = function(session)
    -- GDB also advertises exception filters it rejects before the program runs.
    if session.adapter.id == "gdb" and session.capabilities then
      session.capabilities.exceptionBreakpointFilters = nil
    end
  end
  dap.listeners.after.event_stopped.northstar_gdb = function(session, body)
    if session.adapter.id ~= "gdb" or not session.config.northstar_resume_from_main
      or session.northstar_passed_main then
      return
    end
    session.northstar_passed_main = true
    local attempts = 0
    local function resume()
      attempts = attempts + 1
      if not session.initialized and attempts < 200 then return vim.defer_fn(resume, 25) end
      session:request("stackTrace", { threadId = body.threadId, levels = 1 }, function(err, response)
        local frame = not err and response and response.stackFrames[1]
        if frame and not has_breakpoint(frame) then
          session:request("continue", { threadId = body.threadId }, function() end)
        end
      end)
    end
    resume()
  end
end

function M.setup(dap, options)
  local function adapter(callback)
    local name, spec = M.backend(options.native_backend)
    if not spec then
      util.notify("No native debugger found. Install codelldb (:MasonInstall codelldb), lldb-dap or GDB 14+.",
        vim.log.levels.ERROR)
      return
    end
    spec.id = name
    spec.options = vim.tbl_extend("keep", spec.options or {}, {
      initialize_timeout_sec = 30,
      max_retries = 120, -- connect attempts, 250 ms apart: CodeLLDB is slow on a cold start
    })
    if name == "gdb" then
      spec.enrich_config = function(config, on_config)
        local final = vim.deepcopy(config)
        if final.request == "launch" and not final.stopAtBeginningOfMainSubprogram and not final.stopOnEntry then
          final.stopAtBeginningOfMainSubprogram = true
          final.northstar_resume_from_main = true
        end
        on_config(final)
      end
    end
    callback(spec)
  end
  dap.adapters.native = adapter
  M.patch_gdb(dap)
  -- Names used by VS Code launch.json files.
  dap.adapters.codelldb = adapter
  dap.adapters.lldb = adapter
  dap.adapters.cppdbg = adapter

  local function launch(name, program, extra)
    return vim.tbl_extend("force", {
      type = "native",
      request = "launch",
      name = name,
      program = program,
      cwd = "${workspaceFolder}",
      stopOnEntry = false,
    }, extra or {})
  end
  local attach = {
    type = "native",
    request = "attach",
    name = "Attach to a running process",
    pid = function() return require("dap.utils").pick_process() end,
    cwd = "${workspaceFolder}",
  }

  for _, filetype in ipairs({ "c", "cpp" }) do
    dap.configurations[filetype] = {
      launch("Build and debug current file", M.compile_current),
      launch("Build and debug current file with arguments", M.compile_current, { args = util.input_args }),
      launch("Debug an existing executable", pick_program, { args = util.input_args }),
      attach,
    }
  end
  dap.configurations.rust = {
    launch("Rust: build and debug", M.build_rust),
    launch("Rust: build and debug with arguments", M.build_rust, { args = util.input_args }),
    launch("Debug an existing executable", pick_program, { args = util.input_args }),
    attach,
  }
end

return M
